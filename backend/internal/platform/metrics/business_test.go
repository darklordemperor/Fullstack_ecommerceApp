package metrics

import (
	"strings"
	"testing"
	"time"
)

func exposition() string {
	mu.Lock()
	defer mu.Unlock()
	var b strings.Builder
	writeBusiness(&b)
	return b.String()
}

func TestBusinessSeries(t *testing.T) {
	RecordWorkerPoll("test_worker")
	if body := exposition(); !strings.Contains(body, `worker_items_total{worker="test_worker",result="error"} 0`) {
		t.Fatalf("a polling worker must expose its counters at 0:\n%s", body)
	}
	RecordWorkerItem("test_worker", false)
	RecordWorkerItem("test_worker", true)
	RecordPayment("paid")
	RecordPayment("not a result")
	RecordEmail("failed")
	ObserveEmailQueue(func() int { return 7 })
	RecordProviderCall("test", "send", 20*time.Millisecond, false)
	RecordProviderCall("test", "send", 20*time.Second, true)

	body := exposition()
	for _, want := range []string{
		`worker_last_poll_unixtime{worker="test_worker"} `,
		`worker_items_total{worker="test_worker",result="ok"} 1`,
		`worker_items_total{worker="test_worker",result="error"} 1`,
		`payments_total{result="paid"} 1`,
		`payments_total{result="mismatch"} 0`,
		`emails_total{result="failed"} 1`,
		"email_queue_depth 7\n",
		`provider_request_duration_seconds_bucket{provider="test",operation="send",le="0.025"} 1`,
		`provider_request_duration_seconds_bucket{provider="test",operation="send",le="10"} 1`,
		`provider_request_duration_seconds_bucket{provider="test",operation="send",le="+Inf"} 2`,
		`provider_request_duration_seconds_count{provider="test",operation="send"} 2`,
		`provider_request_failures_total{provider="test",operation="send"} 1`,
		"# TYPE go_goroutines gauge\n",
	} {
		if !strings.Contains(body, want) {
			t.Errorf("missing %q", want)
		}
	}
	if strings.Contains(body, "not a result") {
		t.Error("an unknown result must not create a series")
	}
}
