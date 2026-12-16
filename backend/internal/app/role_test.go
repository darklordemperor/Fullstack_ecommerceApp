package app

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestForRoleSplitsWorkersAndRoutes(t *testing.T) {
	ok := http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) { w.WriteHeader(http.StatusOK) })
	noop := func(context.Context) {}
	application := &Application{
		Handler:           ok,
		Workers:           []func(context.Context){noop},
		BackgroundWorkers: []func(context.Context){noop, noop},
	}
	status := func(handler http.Handler, path string) int {
		recorder := httptest.NewRecorder()
		handler.ServeHTTP(recorder, httptest.NewRequest(http.MethodGet, path, nil))
		return recorder.Code
	}
	for _, tc := range []struct {
		role       string
		workers    int
		productsOK bool
	}{
		{"all", 3, true},
		{"api", 1, true},
		{"worker", 3, false},
	} {
		handler, workers := forRole(tc.role, application)
		if len(workers) != tc.workers {
			t.Errorf("%s runs %d workers, want %d", tc.role, len(workers), tc.workers)
		}
		if got := status(handler, "/api/v1/products") == http.StatusOK; got != tc.productsOK {
			t.Errorf("%s serving the API = %v, want %v", tc.role, got, tc.productsOK)
		}
		for _, path := range []string{"/healthz", "/readyz", "/metrics"} {
			if status(handler, path) != http.StatusOK {
				t.Errorf("%s must answer %s", tc.role, path)
			}
		}
	}
	if len(application.Workers) != 1 {
		t.Fatal("forRole must not grow the application's own worker slice")
	}
}
