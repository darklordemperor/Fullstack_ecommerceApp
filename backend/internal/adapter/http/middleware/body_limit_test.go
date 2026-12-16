package middleware

import (
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
)

func bodyLimitRouter(limit int64, exempt ...string) *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.Use(BodyLimit(limit, exempt...))
	read := func(c *gin.Context) {
		body, err := io.ReadAll(c.Request.Body)
		if err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
			return
		}
		c.JSON(http.StatusOK, gin.H{"bytes": len(body)})
	}
	router.POST("/json", read)
	router.POST("/upload/:id", read)
	return router
}

func TestBodyLimitRefusesADeclaredOversizedBody(t *testing.T) {
	router := bodyLimitRouter(16)
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, httptest.NewRequest(http.MethodPost, "/json", strings.NewReader(strings.Repeat("x", 17))))
	if rec.Code != http.StatusRequestEntityTooLarge {
		t.Fatalf("status = %d, want 413", rec.Code)
	}
	var body struct {
		Code string `json:"code"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil || body.Code != "payload_too_large" {
		t.Fatalf("body = %s, want code payload_too_large", rec.Body.String())
	}
}

func TestBodyLimitCutsOffAnUndeclaredOversizedBody(t *testing.T) {
	router := bodyLimitRouter(16)
	req := httptest.NewRequest(http.MethodPost, "/json", strings.NewReader(strings.Repeat("x", 64)))
	req.ContentLength = -1 // chunked: no length to check up front
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, req)
	if rec.Code != http.StatusBadRequest || !strings.Contains(rec.Body.String(), "request body too large") {
		t.Fatalf("status = %d body = %s, want the read cut off at the limit", rec.Code, rec.Body.String())
	}
}

func TestBodyLimitPassesSmallBodiesAndExemptRoutes(t *testing.T) {
	router := bodyLimitRouter(16, "/upload/:id")
	for _, tc := range []struct {
		path string
		size int
	}{
		{"/json", 16},
		{"/upload/1", 4096},
	} {
		rec := httptest.NewRecorder()
		router.ServeHTTP(rec, httptest.NewRequest(http.MethodPost, tc.path, strings.NewReader(strings.Repeat("x", tc.size))))
		if rec.Code != http.StatusOK {
			t.Fatalf("%s with %d bytes: status = %d, body = %s", tc.path, tc.size, rec.Code, rec.Body.String())
		}
	}
}
