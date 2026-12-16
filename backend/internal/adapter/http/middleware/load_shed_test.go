package middleware

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
)

// shedRouter answers /work only once release is closed, so tests can hold
// requests in flight; /healthz answers at once.
func shedRouter(limit int, wait time.Duration, shed *atomic.Int64, release chan struct{}, started chan struct{}) *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.Use(LoadShed(limit, wait, func() { shed.Add(1) }, "/healthz"))
	router.GET("/work", func(c *gin.Context) {
		started <- struct{}{}
		<-release
		c.Status(http.StatusOK)
	})
	router.GET("/healthz", func(c *gin.Context) { c.Status(http.StatusOK) })
	return router
}

func serve(router http.Handler, path string) *httptest.ResponseRecorder {
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, path, nil))
	return rec
}

func TestLoadShedRefusesPastTheCapAndRecovers(t *testing.T) {
	var shed atomic.Int64
	release := make(chan struct{})
	started := make(chan struct{}, 4)
	router := shedRouter(2, 20*time.Millisecond, &shed, release, started)

	var wg sync.WaitGroup
	for range 2 {
		wg.Go(func() {
			if rec := serve(router, "/work"); rec.Code != http.StatusOK {
				t.Errorf("in-cap request status %d", rec.Code)
			}
		})
	}
	<-started
	<-started

	began := time.Now()
	refused := serve(router, "/work")
	if refused.Code != http.StatusServiceUnavailable || !strings.Contains(refused.Body.String(), `"overloaded"`) {
		t.Fatalf("status %d body %s, want 503 overloaded", refused.Code, refused.Body.String())
	}
	if refused.Header().Get("Retry-After") == "" {
		t.Fatal("no Retry-After on a shed request")
	}
	if waited := time.Since(began); waited < 20*time.Millisecond || waited > time.Second {
		t.Fatalf("refused after %v: it should wait the configured 20 ms, not queue", waited)
	}
	if shed.Load() != 1 {
		t.Fatalf("shed counter %d, want 1", shed.Load())
	}
	// Health checks answer even at the cap.
	if rec := serve(router, "/healthz"); rec.Code != http.StatusOK {
		t.Fatalf("health check at the cap: %d", rec.Code)
	}

	close(release)
	wg.Wait()
	go func() { <-started }()
	if rec := serve(router, "/work"); rec.Code != http.StatusOK {
		t.Fatalf("after the burst: status %d, want the slots back", rec.Code)
	}
}

func TestLoadShedLetsAWaitingRequestTakeAFreedSlot(t *testing.T) {
	var shed atomic.Int64
	release := make(chan struct{})
	started := make(chan struct{}, 4)
	router := shedRouter(1, time.Second, &shed, release, started)

	done := make(chan int)
	go func() { done <- serve(router, "/work").Code }()
	<-started
	waiting := make(chan int)
	go func() { waiting <- serve(router, "/work").Code }()
	time.Sleep(30 * time.Millisecond) // the second request is now waiting for a slot
	close(release)
	if code := <-done; code != http.StatusOK {
		t.Fatalf("first request %d", code)
	}
	<-started
	if code := <-waiting; code != http.StatusOK {
		t.Fatalf("waiting request %d, want it served once the slot freed", code)
	}
	if shed.Load() != 0 {
		t.Fatalf("shed %d requests that fit within the wait", shed.Load())
	}
}

func TestLoadShedOffWhenTheCapIsZero(t *testing.T) {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.Use(LoadShed(0, 0, nil))
	router.GET("/work", func(c *gin.Context) { c.Status(http.StatusOK) })
	if rec := serve(router, "/work"); rec.Code != http.StatusOK {
		t.Fatalf("status %d", rec.Code)
	}
}
