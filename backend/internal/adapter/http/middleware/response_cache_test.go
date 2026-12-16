package middleware

import (
	"net/http"
	"net/http/httptest"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
)

func cacheRouter(rc *ResponseCache, calls *atomic.Int64, status *atomic.Int64) *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.Use(rc.InvalidateOnWrite("/api/v1/products"))
	router.GET("/api/v1/products", rc.Cache(), func(c *gin.Context) {
		n := calls.Add(1)
		code := int(status.Load())
		if code == 0 {
			code = http.StatusOK
		}
		c.JSON(code, gin.H{"call": n, "page": c.Query("page")})
	})
	router.POST("/api/v1/products", func(c *gin.Context) { c.Status(http.StatusCreated) })
	router.POST("/api/v1/cart", func(c *gin.Context) { c.Status(http.StatusCreated) })
	return router
}

func fetch(router http.Handler, target string, header map[string]string) *httptest.ResponseRecorder {
	request := httptest.NewRequest(http.MethodGet, target, nil)
	for key, value := range header {
		request.Header.Set(key, value)
	}
	recorder := httptest.NewRecorder()
	router.ServeHTTP(recorder, request)
	return recorder
}

func TestResponseCacheServesRepeatsWithinTTLAndKeysByQuery(t *testing.T) {
	var calls, status atomic.Int64
	clock := time.Unix(1000, 0)
	var clockMu sync.Mutex
	rc := NewResponseCache(5*time.Second, 10, nil)
	rc.now = func() time.Time { clockMu.Lock(); defer clockMu.Unlock(); return clock }
	router := cacheRouter(rc, &calls, &status)

	first := fetch(router, "/api/v1/products?page=1", nil)
	second := fetch(router, "/api/v1/products?page=1", nil)
	if first.Code != http.StatusOK || second.Body.String() != first.Body.String() || calls.Load() != 1 {
		t.Fatalf("repeat not served from cache: calls=%d %q %q", calls.Load(), first.Body, second.Body)
	}
	if second.Header().Get("Content-Type") != first.Header().Get("Content-Type") || first.Header().Get("ETag") == "" {
		t.Fatalf("headers: %v / %v", first.Header(), second.Header())
	}
	fetch(router, "/api/v1/products?page=2", nil)
	if calls.Load() != 2 {
		t.Fatalf("another query must miss, calls=%d", calls.Load())
	}
	clockMu.Lock()
	clock = clock.Add(6 * time.Second)
	clockMu.Unlock()
	fetch(router, "/api/v1/products?page=1", nil)
	if calls.Load() != 3 {
		t.Fatalf("expired entry must be read again, calls=%d", calls.Load())
	}
}

func TestResponseCacheAnswersNotModifiedForCurrentETag(t *testing.T) {
	var calls, status atomic.Int64
	rc := NewResponseCache(5*time.Second, 10, nil)
	router := cacheRouter(rc, &calls, &status)
	etag := fetch(router, "/api/v1/products", nil).Header().Get("ETag")
	again := fetch(router, "/api/v1/products", map[string]string{"If-None-Match": `"other", ` + etag})
	if again.Code != http.StatusNotModified || again.Body.Len() != 0 || again.Header().Get("ETag") != etag {
		t.Fatalf("want 304 with the ETag and no body, got %d %q %v", again.Code, again.Body, again.Header())
	}
	if again.Header().Get("Cache-Control") != "no-cache" {
		t.Fatalf("Cache-Control: %q", again.Header().Get("Cache-Control"))
	}
}

func TestResponseCacheWithoutTTLStillRevalidates(t *testing.T) {
	var calls, status atomic.Int64
	rc := NewResponseCache(0, 10, nil)
	router := cacheRouter(rc, &calls, &status)
	etag := fetch(router, "/api/v1/products", nil).Header().Get("ETag")
	// Each call answers a new body ("call" counts up), so the old ETag is stale.
	changed := fetch(router, "/api/v1/products", map[string]string{"If-None-Match": etag})
	if changed.Code != http.StatusOK || calls.Load() != 2 || changed.Header().Get("ETag") == etag {
		t.Fatalf("a changed body must be sent in full: %d calls=%d", changed.Code, calls.Load())
	}
	same := fetch(router, "/api/v1/products", map[string]string{"If-None-Match": etag})
	if same.Code != http.StatusOK || len(rc.entries) != 0 {
		t.Fatalf("ttl 0 must not store: %d entries=%d", same.Code, len(rc.entries))
	}
}

func TestResponseCacheNeverStoresErrors(t *testing.T) {
	var calls, status atomic.Int64
	rc := NewResponseCache(5*time.Second, 10, nil)
	router := cacheRouter(rc, &calls, &status)
	status.Store(http.StatusInternalServerError)
	if got := fetch(router, "/api/v1/products", nil); got.Code != http.StatusInternalServerError || got.Header().Get("ETag") != "" {
		t.Fatalf("error must pass through untouched: %d %v", got.Code, got.Header())
	}
	status.Store(0)
	fetch(router, "/api/v1/products", nil)
	if calls.Load() != 2 {
		t.Fatalf("an error must not be cached, calls=%d", calls.Load())
	}
}

func TestResponseCacheEmptiesOnCatalogWritesOnly(t *testing.T) {
	var calls, status atomic.Int64
	rc := NewResponseCache(time.Minute, 10, nil)
	router := cacheRouter(rc, &calls, &status)
	fetch(router, "/api/v1/products", nil)
	router.ServeHTTP(httptest.NewRecorder(), httptest.NewRequest(http.MethodPost, "/api/v1/cart", nil))
	fetch(router, "/api/v1/products", nil)
	if calls.Load() != 1 {
		t.Fatalf("an unrelated write must keep the cache, calls=%d", calls.Load())
	}
	router.ServeHTTP(httptest.NewRecorder(), httptest.NewRequest(http.MethodPost, "/api/v1/products", nil))
	fetch(router, "/api/v1/products", nil)
	if calls.Load() != 2 {
		t.Fatalf("a catalog write must empty the cache, calls=%d", calls.Load())
	}
}

func TestResponseCacheCoalescesConcurrentMisses(t *testing.T) {
	gin.SetMode(gin.TestMode)
	var calls atomic.Int64
	release := make(chan struct{})
	rc := NewResponseCache(time.Minute, 10, nil)
	router := gin.New()
	router.GET("/slow", rc.Cache(), func(c *gin.Context) {
		calls.Add(1)
		<-release
		c.String(http.StatusOK, "body")
	})
	var wg sync.WaitGroup
	results := make([]string, 20)
	for i := range results {
		wg.Add(1)
		go func(i int) {
			defer wg.Done()
			results[i] = fetch(router, "/slow", nil).Body.String()
		}(i)
	}
	time.Sleep(50 * time.Millisecond)
	close(release)
	wg.Wait()
	if calls.Load() != 1 {
		t.Fatalf("20 concurrent misses ran the handler %d times", calls.Load())
	}
	for i, body := range results {
		if body != "body" {
			t.Fatalf("request %d got %q", i, body)
		}
	}
}

func TestResponseCacheBoundsEntries(t *testing.T) {
	var calls, status atomic.Int64
	rc := NewResponseCache(time.Minute, 2, nil)
	router := cacheRouter(rc, &calls, &status)
	for _, page := range []string{"1", "2", "3"} {
		fetch(router, "/api/v1/products?page="+page, nil)
	}
	if len(rc.entries) != 2 {
		t.Fatalf("want at most 2 entries, got %d", len(rc.entries))
	}
	fetch(router, "/api/v1/products?page=3", nil)
	if calls.Load() != 4 {
		t.Fatalf("the entry over the bound is not kept, calls=%d", calls.Load())
	}
}
