package middleware

import (
	"bufio"
	"bytes"
	"compress/gzip"
	"errors"
	"net"
	"net/http"
	"strconv"
	"strings"
	"sync"

	"github.com/gin-gonic/gin"
)

// GzipMinBytes is the smallest response worth compressing: below it gzip's
// header and CPU cost more than the bytes saved.
const GzipMinBytes = 1024

var gzipWriters = sync.Pool{
	New: func() any {
		// BestSpeed: JSON shrinks most of the way at a fraction of the CPU of
		// higher levels, and this runs on every large response.
		w, _ := gzip.NewWriterLevel(nil, gzip.BestSpeed)
		return w
	},
}

// Gzip compresses JSON and text responses of at least GzipMinBytes for
// clients that send Accept-Encoding: gzip. Event streams (chat), already
// compressed bodies (images, PDFs) and small responses go out unchanged. The
// first GzipMinBytes are buffered to decide; the status and headers are
// written only then, so Content-Length and Content-Encoding stay correct.
func Gzip() gin.HandlerFunc {
	return func(c *gin.Context) {
		if !acceptsGzip(c.Request) || c.Request.Method == http.MethodHead {
			c.Next()
			return
		}
		// Gin sets 404 before the middlewares of an unknown route run, and
		// writes its text after them: start from its status, hand its writer
		// back.
		original := c.Writer
		writer := &gzipResponseWriter{ResponseWriter: original, status: original.Status()}
		c.Writer = writer
		defer func() {
			writer.finish()
			c.Writer = original
		}()
		c.Header("Vary", "Accept-Encoding")
		c.Next()
	}
}

func acceptsGzip(r *http.Request) bool {
	for _, part := range strings.Split(r.Header.Get("Accept-Encoding"), ",") {
		coding, params, _ := strings.Cut(strings.TrimSpace(part), ";")
		if strings.EqualFold(strings.TrimSpace(coding), "gzip") && !strings.Contains(strings.ReplaceAll(params, " ", ""), "q=0") {
			return true
		}
	}
	return false
}

// compressible says whether a response of this content type gains from gzip.
func compressible(contentType string) bool {
	mediaType, _, _ := strings.Cut(contentType, ";")
	mediaType = strings.TrimSpace(strings.ToLower(mediaType))
	switch {
	case mediaType == "text/event-stream":
		return false // a stream must reach the client as each event is flushed
	case strings.HasPrefix(mediaType, "text/"),
		mediaType == "application/json",
		mediaType == "application/problem+json",
		mediaType == "application/javascript",
		mediaType == "image/svg+xml":
		return true
	default:
		return false
	}
}

type gzipMode int

const (
	gzipUndecided gzipMode = iota
	gzipOn
	gzipOff
)

// gzipResponseWriter holds back the status, headers and the first bytes
// until it knows whether to compress.
type gzipResponseWriter struct {
	gin.ResponseWriter
	status      int
	wroteHeader bool
	mode        gzipMode
	pending     bytes.Buffer
	gz          *gzip.Writer
}

func (w *gzipResponseWriter) WriteHeader(code int) {
	if w.wroteHeader {
		return
	}
	w.status = code
	w.wroteHeader = true
}

func (w *gzipResponseWriter) WriteHeaderNow() {
	w.decide(true)
}

func (w *gzipResponseWriter) Status() int {
	if w.mode == gzipUndecided {
		return w.status
	}
	return w.ResponseWriter.Status()
}

func (w *gzipResponseWriter) Written() bool {
	return w.mode != gzipUndecided || w.ResponseWriter.Written()
}

func (w *gzipResponseWriter) Write(data []byte) (int, error) {
	w.wroteHeader = true
	switch w.mode {
	case gzipOn:
		return w.gz.Write(data)
	case gzipOff:
		return w.ResponseWriter.Write(data)
	}
	if !compressible(w.Header().Get("Content-Type")) || w.bodyless() || w.Header().Get("Content-Encoding") != "" {
		w.decide(false)
		return w.ResponseWriter.Write(data)
	}
	w.pending.Write(data)
	if w.pending.Len() >= GzipMinBytes {
		w.decide(true)
		if err := w.flushPending(); err != nil {
			return 0, err
		}
	}
	return len(data), nil
}

func (w *gzipResponseWriter) WriteString(s string) (int, error) {
	return w.Write([]byte(s))
}

func (w *gzipResponseWriter) bodyless() bool {
	return w.status == http.StatusNoContent || w.status == http.StatusNotModified || w.status < 200
}

// decide fixes the mode and sends the status and headers.
func (w *gzipResponseWriter) decide(compress bool) {
	if w.mode != gzipUndecided {
		return
	}
	if compress && compressible(w.Header().Get("Content-Type")) && !w.bodyless() && w.Header().Get("Content-Encoding") == "" {
		w.mode = gzipOn
		w.Header().Set("Content-Encoding", "gzip")
		w.Header().Del("Content-Length")
		w.gz = gzipWriters.Get().(*gzip.Writer)
		w.gz.Reset(w.ResponseWriter)
	} else {
		w.mode = gzipOff
	}
	w.ResponseWriter.WriteHeader(w.status)
	w.ResponseWriter.WriteHeaderNow()
}

func (w *gzipResponseWriter) flushPending() error {
	if w.pending.Len() == 0 {
		return nil
	}
	var err error
	if w.mode == gzipOn {
		_, err = w.gz.Write(w.pending.Bytes())
	} else {
		_, err = w.ResponseWriter.Write(w.pending.Bytes())
	}
	w.pending.Reset()
	return err
}

// finish sends a small held-back body uncompressed, or closes the gzip stream.
func (w *gzipResponseWriter) finish() {
	if w.mode == gzipUndecided {
		if !w.wroteHeader && w.pending.Len() == 0 {
			return // nothing was written: leave the response to gin
		}
		w.mode = gzipOff
		if w.pending.Len() > 0 {
			w.Header().Set("Content-Length", strconv.Itoa(w.pending.Len()))
		}
		w.ResponseWriter.WriteHeader(w.status)
		w.ResponseWriter.WriteHeaderNow()
	}
	_ = w.flushPending()
	if w.gz != nil {
		_ = w.gz.Close()
		w.gz.Reset(nil)
		gzipWriters.Put(w.gz)
		w.gz = nil
	}
}

// Flush sends what is buffered: an event stream never compresses, so it
// reaches the client as each event is written.
func (w *gzipResponseWriter) Flush() {
	if w.mode == gzipUndecided {
		w.decide(w.pending.Len() >= GzipMinBytes)
	}
	_ = w.flushPending()
	if w.gz != nil {
		_ = w.gz.Flush()
	}
	w.ResponseWriter.Flush()
}

func (w *gzipResponseWriter) Hijack() (net.Conn, *bufio.ReadWriter, error) {
	if w.mode != gzipUndecided {
		return nil, nil, errors.New("gzip: response already started")
	}
	return w.ResponseWriter.Hijack()
}

// Unwrap lets http.ResponseController reach the connection (the chat stream
// lifts its write deadline through it).
func (w *gzipResponseWriter) Unwrap() http.ResponseWriter {
	return w.ResponseWriter
}
