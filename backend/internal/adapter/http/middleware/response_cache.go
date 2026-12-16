package middleware

import (
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/gin-gonic/gin"
)

// MaxCachedResponseBytes bounds one cached body; larger responses are
// served but not kept.
const MaxCachedResponseBytes = 512 << 10

// ResponseCache keeps successful responses of public, viewer-independent
// GET routes (catalog pages, product detail, storefronts, running flash
// sales) for a short time, keyed by path and query, and gives every response
// of those routes an ETag so a client holding it gets 304 Not Modified
// without the body.
//
// Only routes whose handlers never read who is asking may use it: a cached
// response is served to everyone. Concurrent misses for one key wait for the
// first request's response rather than each querying the database.
// Successful writes to the catalog (InvalidateOnWrite) empty this instance's
// cache; other instances catch up within the TTL, so stock and counts on
// public pages may lag by up to the TTL (checkout re-checks stock in its
// transaction). A zero TTL keeps only the ETag handling.
type ResponseCache struct {
	ttl        time.Duration
	maxEntries int
	now        func() time.Time
	record     func(result string)

	mu         sync.Mutex
	entries    map[string]*cachedResponse
	inflight   map[string]chan struct{}
	generation uint64
}

type cachedResponse struct {
	status      int
	contentType string
	body        []byte
	etag        string
	expires     time.Time
}

// NewResponseCache creates a cache keeping up to maxEntries responses for
// ttl. record, if set, is told "hit", "miss" or "not_modified" per request.
func NewResponseCache(ttl time.Duration, maxEntries int, record func(result string)) *ResponseCache {
	if record == nil {
		record = func(string) {}
	}
	return &ResponseCache{
		ttl: ttl, maxEntries: maxEntries, now: time.Now, record: record,
		entries: map[string]*cachedResponse{}, inflight: map[string]chan struct{}{},
	}
}

// Invalidate drops every cached response.
func (rc *ResponseCache) Invalidate() {
	rc.mu.Lock()
	rc.entries = map[string]*cachedResponse{}
	rc.generation++
	rc.mu.Unlock()
}

// InvalidateOnWrite empties the cache after a successful POST, PUT, PATCH or
// DELETE whose path starts with one of prefixes (the routes that change what
// the cached pages show).
func (rc *ResponseCache) InvalidateOnWrite(prefixes ...string) gin.HandlerFunc {
	return func(c *gin.Context) {
		c.Next()
		switch c.Request.Method {
		case http.MethodGet, http.MethodHead, http.MethodOptions:
			return
		}
		if c.Writer.Status() >= http.StatusBadRequest {
			return
		}
		path := c.Request.URL.Path
		for _, prefix := range prefixes {
			if strings.HasPrefix(path, prefix) {
				rc.Invalidate()
				return
			}
		}
	}
}

// Cache serves the route's GET responses from the cache and adds ETags.
func (rc *ResponseCache) Cache() gin.HandlerFunc {
	return func(c *gin.Context) {
		if c.Request.Method != http.MethodGet {
			c.Next()
			return
		}
		key := c.Request.URL.RequestURI()
		if rc.ttl <= 0 {
			rc.serveFresh(c, key, 0, false)
			return
		}
		for {
			rc.mu.Lock()
			if entry, ok := rc.entries[key]; ok && rc.now().Before(entry.expires) {
				rc.mu.Unlock()
				rc.write(c, entry, "hit")
				c.Abort()
				return
			}
			wait, busy := rc.inflight[key]
			if !busy {
				done := make(chan struct{})
				rc.inflight[key] = done
				generation := rc.generation
				rc.mu.Unlock()
				func() {
					defer func() {
						rc.mu.Lock()
						delete(rc.inflight, key)
						rc.mu.Unlock()
						close(done)
					}()
					rc.serveFresh(c, key, generation, true)
				}()
				return
			}
			rc.mu.Unlock()
			select {
			case <-wait:
				// Look again: served from the entry, or (when the first
				// request failed or was not cacheable) become the next leader.
			case <-c.Request.Context().Done():
				c.Abort()
				return
			}
		}
	}
}

// serveFresh runs the handler with its body held back, adds the ETag (and
// answers 304 when the client has it), and stores a 200 response when store
// is set and no invalidation happened meanwhile.
func (rc *ResponseCache) serveFresh(c *gin.Context, key string, generation uint64, store bool) {
	original := c.Writer
	buffer := &bufferedResponseWriter{ResponseWriter: original, status: http.StatusOK}
	c.Writer = buffer
	c.Next()
	c.Writer = original
	if buffer.status != http.StatusOK || buffer.body.Len() > MaxCachedResponseBytes {
		buffer.release()
		return
	}
	body := bytes.Clone(buffer.body.Bytes())
	entry := &cachedResponse{
		status: http.StatusOK, contentType: buffer.Header().Get("Content-Type"),
		body: body, etag: etagOf(body), expires: rc.now().Add(rc.ttl),
	}
	if store {
		rc.mu.Lock()
		if rc.generation == generation {
			if len(rc.entries) >= rc.maxEntries {
				rc.evictExpired()
			}
			if len(rc.entries) < rc.maxEntries {
				rc.entries[key] = entry
			}
		}
		rc.mu.Unlock()
	}
	rc.write(c, entry, "miss")
}

// evictExpired drops expired entries; the caller holds mu.
func (rc *ResponseCache) evictExpired() {
	now := rc.now()
	for key, entry := range rc.entries {
		if !now.Before(entry.expires) {
			delete(rc.entries, key)
		}
	}
}

func (rc *ResponseCache) write(c *gin.Context, entry *cachedResponse, result string) {
	header := c.Writer.Header()
	header.Set("ETag", entry.etag)
	// Clients may keep the body but must revalidate it (a cheap 304).
	header.Set("Cache-Control", "no-cache")
	if etagMatches(c.Request.Header.Get("If-None-Match"), entry.etag) {
		rc.record("not_modified")
		c.Writer.WriteHeader(http.StatusNotModified)
		c.Writer.WriteHeaderNow()
		return
	}
	rc.record(result)
	if entry.contentType != "" {
		header.Set("Content-Type", entry.contentType)
	}
	c.Writer.WriteHeader(entry.status)
	_, _ = c.Writer.Write(entry.body)
}

func etagOf(body []byte) string {
	sum := sha256.Sum256(body)
	return `"` + hex.EncodeToString(sum[:16]) + `"`
}

// etagMatches implements If-None-Match's weak comparison over a list.
func etagMatches(header, etag string) bool {
	if header == "" {
		return false
	}
	for _, candidate := range strings.Split(header, ",") {
		candidate = strings.TrimPrefix(strings.TrimSpace(candidate), "W/")
		if candidate == "*" || candidate == etag {
			return true
		}
	}
	return false
}

// bufferedResponseWriter holds the status and body until the cache decides
// what to send. Headers go to the real writer's header map directly.
type bufferedResponseWriter struct {
	gin.ResponseWriter
	status  int
	body    bytes.Buffer
	written bool
}

func (w *bufferedResponseWriter) WriteHeader(code int) {
	if !w.written {
		w.status = code
	}
}

func (w *bufferedResponseWriter) WriteHeaderNow() { w.written = true }

func (w *bufferedResponseWriter) Status() int { return w.status }

func (w *bufferedResponseWriter) Written() bool { return w.written || w.body.Len() > 0 }

func (w *bufferedResponseWriter) Size() int { return w.body.Len() }

func (w *bufferedResponseWriter) Write(data []byte) (int, error) {
	w.written = true
	return w.body.Write(data)
}

func (w *bufferedResponseWriter) WriteString(s string) (int, error) {
	return w.Write([]byte(s))
}

// release sends a response the cache does not handle (an error, a large
// body) as the handler produced it.
func (w *bufferedResponseWriter) release() {
	w.ResponseWriter.WriteHeader(w.status)
	if w.body.Len() > 0 {
		_, _ = w.ResponseWriter.Write(w.body.Bytes())
	} else {
		w.ResponseWriter.WriteHeaderNow()
	}
}

// Flush is a no-op: the body is sent whole once the handler returns.
func (w *bufferedResponseWriter) Flush() {}
