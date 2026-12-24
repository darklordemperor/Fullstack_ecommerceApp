package middleware

import (
	"compress/gzip"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
)

func gzipRouter() *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.Use(Gzip())
	router.GET("/big", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"items": strings.Repeat("product ", 1000)})
	})
	router.GET("/small", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"ok": true})
	})
	router.GET("/pdf", func(c *gin.Context) {
		c.Data(http.StatusOK, "application/pdf", []byte(strings.Repeat("%PDF", 1000)))
	})
	router.GET("/missing", func(c *gin.Context) {
		c.JSON(http.StatusNotFound, gin.H{"error": strings.Repeat("not found ", 300)})
	})
	router.GET("/empty", func(c *gin.Context) { c.Status(http.StatusNoContent) })
	router.GET("/events", func(c *gin.Context) {
		c.Header("Content-Type", "text/event-stream")
		c.Status(http.StatusOK)
		for range 3 {
			_, _ = io.WriteString(c.Writer, "event: changed\ndata: {}\n\n")
			c.Writer.Flush()
			time.Sleep(10 * time.Millisecond)
		}
	})
	return router
}

func get(t *testing.T, router http.Handler, path string, acceptGzip bool) *httptest.ResponseRecorder {
	t.Helper()
	req := httptest.NewRequest(http.MethodGet, path, nil)
	if acceptGzip {
		req.Header.Set("Accept-Encoding", "br, gzip")
	}
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, req)
	return rec
}

func TestGzipCompressesLargeJSON(t *testing.T) {
	rec := get(t, gzipRouter(), "/big", true)
	if rec.Code != http.StatusOK || rec.Header().Get("Content-Encoding") != "gzip" {
		t.Fatalf("status %d, encoding %q: want gzip", rec.Code, rec.Header().Get("Content-Encoding"))
	}
	if rec.Header().Get("Vary") != "Accept-Encoding" || rec.Header().Get("Content-Length") != "" {
		t.Fatalf("headers %v: want Vary and no stale Content-Length", rec.Header())
	}
	reader, err := gzip.NewReader(rec.Body)
	if err != nil {
		t.Fatal(err)
	}
	plain, err := io.ReadAll(reader)
	if err != nil {
		t.Fatal(err)
	}
	if !strings.HasPrefix(string(plain), `{"items":"product product`) {
		t.Fatalf("decoded body %.40q", plain)
	}
	if rec.Body.Len() >= len(plain)/4 {
		t.Fatalf("compressed %d of %d bytes: expected repetitive JSON to shrink", rec.Body.Len(), len(plain))
	}
}

func TestGzipKeepsErrorStatusWhenCompressing(t *testing.T) {
	rec := get(t, gzipRouter(), "/missing", true)
	if rec.Code != http.StatusNotFound || rec.Header().Get("Content-Encoding") != "gzip" {
		t.Fatalf("status %d encoding %q", rec.Code, rec.Header().Get("Content-Encoding"))
	}
}

func TestGzipLeavesOtherResponsesAlone(t *testing.T) {
	router := gzipRouter()
	for _, tc := range []struct {
		name, path string
		accept     bool
		status     int
	}{
		{"client without gzip", "/big", false, http.StatusOK},
		{"small body", "/small", true, http.StatusOK},
		{"already compressed type", "/pdf", true, http.StatusOK},
		{"no body", "/empty", true, http.StatusNoContent},
	} {
		rec := get(t, router, tc.path, tc.accept)
		if rec.Code != tc.status || rec.Header().Get("Content-Encoding") != "" {
			t.Fatalf("%s: status %d encoding %q", tc.name, rec.Code, rec.Header().Get("Content-Encoding"))
		}
	}
	small := get(t, router, "/small", true)
	if small.Body.String() != `{"ok":true}` || small.Header().Get("Content-Length") != "11" {
		t.Fatalf("small body %q length %q", small.Body.String(), small.Header().Get("Content-Length"))
	}
}

func TestGzipNeverHoldsBackAnEventStream(t *testing.T) {
	server := httptest.NewServer(gzipRouter())
	defer server.Close()
	req, _ := http.NewRequest(http.MethodGet, server.URL+"/events", nil)
	req.Header.Set("Accept-Encoding", "gzip")
	resp, err := http.DefaultTransport.RoundTrip(req) // no transparent decoding
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = resp.Body.Close() }()
	if resp.Header.Get("Content-Encoding") != "" {
		t.Fatalf("event stream encoded %q", resp.Header.Get("Content-Encoding"))
	}
	first := make([]byte, len("event: changed"))
	if _, err := io.ReadFull(resp.Body, first); err != nil || string(first) != "event: changed" {
		t.Fatalf("first event %q, %v", first, err)
	}
}

// BenchmarkGzipCatalogPage measures what compression costs per response: a
// catalog-sized JSON body (about 20 KB) through the router with and without
// the middleware. Run: go test -bench GzipCatalogPage ./internal/adapter/http/middleware/
func BenchmarkGzipCatalogPage(b *testing.B) {
	gin.SetMode(gin.TestMode)
	items := make([]gin.H, 20)
	for i := range items {
		items[i] = gin.H{
			"id": "6b225dc3db5e592e71928a09", "name": "Wireless Cotton Lamp", "category": "Electronics",
			"description": strings.Repeat("A volume seed product for load testing. ", 12),
			"price":       1290.0, "stock": 24, "seller_name": "Demo Seller Shop", "images": []string{},
		}
	}
	for _, compress := range []bool{false, true} {
		router := gin.New()
		if compress {
			router.Use(Gzip())
		}
		router.GET("/products", func(c *gin.Context) {
			c.JSON(http.StatusOK, gin.H{"data": gin.H{"items": items}})
		})
		name := "plain"
		if compress {
			name = "gzip"
		}
		b.Run(name, func(b *testing.B) {
			req := httptest.NewRequest(http.MethodGet, "/products", nil)
			req.Header.Set("Accept-Encoding", "gzip")
			var size int
			for b.Loop() {
				rec := httptest.NewRecorder()
				router.ServeHTTP(rec, req)
				size = rec.Body.Len()
			}
			b.ReportMetric(float64(size), "bytes/response")
		})
	}
}

func TestGzipKeepsUnknownRoutesNotFound(t *testing.T) {
	for _, acceptGzip := range []bool{true, false} {
		rec := get(t, gzipRouter(), "/nowhere", acceptGzip)
		if rec.Code != http.StatusNotFound || !strings.Contains(rec.Body.String(), "not found") {
			t.Errorf("gzip %v: status %d, body %q, want gin's 404", acceptGzip, rec.Code, rec.Body.String())
		}
	}
}
