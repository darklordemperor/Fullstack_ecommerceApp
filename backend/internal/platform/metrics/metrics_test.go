package metrics

import (
	"net/http"
	"net/http/httptest"
	"strconv"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
)

func TestExpositionUsesRouteTemplateNotRawPath(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(Middleware())
	r.GET("/api/products/:id", func(c *gin.Context) { c.Status(http.StatusOK) })
	r.GET("/metrics", Handler())
	RecordNotificationFanout("poll")
	RecordNotificationFanout("completed")
	RecordNotificationFanout("failed")
	RecordRefundReconciliation("poll")
	RecordRefundReconciliation("completed")
	RecordRefundReconciliation("pending")
	RecordRefundReconciliation("failed")

	// Record one observation against a parameterized route.
	r.ServeHTTP(httptest.NewRecorder(), httptest.NewRequest(http.MethodGet, "/api/products/42", nil))

	// Scrape.
	w := httptest.NewRecorder()
	r.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/metrics", nil))

	if w.Code != http.StatusOK {
		t.Fatalf("expected 200 from /metrics, got %d", w.Code)
	}
	body := w.Body.String()

	if !strings.Contains(body, `route="/api/products/:id"`) {
		t.Fatalf("expected the route template label, got:\n%s", body)
	}
	if strings.Contains(body, `route="/api/products/42"`) {
		t.Fatalf("raw id leaked into a label — this is a cardinality bug:\n%s", body)
	}
	for _, want := range []string{
		"http_requests_total{",
		"http_request_duration_seconds_bucket{",
		"http_request_duration_seconds_count{",
		"http_requests_in_flight",
		`notification_fanout_events_total{result="completed"} 1`,
		`notification_fanout_events_total{result="failed"} 1`,
		"notification_fanout_worker_last_poll_unixtime",
		`refund_reconciliation_events_total{result="completed"} 1`,
		`refund_reconciliation_events_total{result="pending"} 1`,
		`refund_reconciliation_events_total{result="failed"} 1`,
		"refund_reconciliation_worker_last_poll_unixtime",
	} {
		if !strings.Contains(body, want) {
			t.Fatalf("expected %q in the exposition output, got:\n%s", want, body)
		}
	}
}

func TestShedRequestsAreCounted(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.GET("/metrics", Handler())
	scrape := func() string {
		w := httptest.NewRecorder()
		r.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/metrics", nil))
		return w.Body.String()
	}
	mu.Lock()
	before := shedRequests
	mu.Unlock()
	RecordShed()
	RecordShed()
	body := scrape()
	want := "http_requests_shed_total " + strconv.FormatUint(before+2, 10) + "\n"
	if !strings.Contains(body, "# TYPE http_requests_shed_total counter") || !strings.Contains(body, want) {
		t.Fatalf("want %q in:\n%s", want, body)
	}
}
