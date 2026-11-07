package handler

import (
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"ecommerce/backend/internal/platform/config"
	"github.com/gin-gonic/gin"
)

func TestMarketplaceAssociationDocumentsUseReleaseIdentity(t *testing.T) {
	t.Parallel()
	gin.SetMode(gin.TestMode)
	handler := &MarketplaceLinkHandler{config: config.Config{
		AndroidAppID: "com.company.shop",
		AndroidSHA256Fingerprints: []string{
			"AA:BB:CC",
		},
		AppleAppID: "TEAMID.com.company.shop",
	}}

	androidRecorder := httptest.NewRecorder()
	androidContext, _ := gin.CreateTestContext(androidRecorder)
	handler.AssetLinks(androidContext)
	if androidRecorder.Code != http.StatusOK ||
		!strings.Contains(androidRecorder.Body.String(), "com.company.shop") ||
		!strings.Contains(androidRecorder.Body.String(), "AA:BB:CC") {
		t.Fatalf("unexpected assetlinks response: %s", androidRecorder.Body.String())
	}

	appleRecorder := httptest.NewRecorder()
	appleContext, _ := gin.CreateTestContext(appleRecorder)
	handler.AppleAssociation(appleContext)
	appleBody := appleRecorder.Body.String()
	if appleRecorder.Code != http.StatusOK ||
		!strings.Contains(appleBody, "TEAMID.com.company.shop") ||
		!strings.Contains(appleBody, "/products/*") ||
		!strings.Contains(appleBody, "/sellers/*") {
		t.Fatalf("unexpected Apple association response: %s", appleBody)
	}
}

func TestMarketplaceSharePageInternalErrorShowsTraceReference(t *testing.T) {
	t.Parallel()
	gin.SetMode(gin.TestMode)
	recorder := httptest.NewRecorder()
	context, _ := gin.CreateTestContext(recorder)
	context.Request = httptest.NewRequest(
		http.MethodGet,
		"/products/507f1f77bcf86cd799439011",
		nil,
	)
	context.Set("request_id", "request-reference")
	context.Set("trace_id", "trace-reference")

	(&MarketplaceLinkHandler{}).renderInternal(
		context,
		"Product temporarily unavailable",
		errors.New("database unavailable"),
	)

	if recorder.Code != http.StatusInternalServerError {
		t.Fatalf("expected 500, got %d", recorder.Code)
	}
	if !strings.Contains(recorder.Body.String(), "trace-reference") {
		t.Fatalf("expected trace reference in fallback HTML: %s", recorder.Body.String())
	}
	if recorder.Header().Get("Cache-Control") != "no-store" {
		t.Fatalf("error page must not be cached")
	}
}

func TestMarketplaceMissingPageIsSafeNonCached404(t *testing.T) {
	t.Parallel()
	gin.SetMode(gin.TestMode)
	recorder := httptest.NewRecorder()
	context, _ := gin.CreateTestContext(recorder)

	(&MarketplaceLinkHandler{}).renderMissing(context, "Product unavailable")

	if recorder.Code != http.StatusNotFound {
		t.Fatalf("expected 404, got %d", recorder.Code)
	}
	body := recorder.Body.String()
	if !strings.Contains(body, "no longer available") ||
		strings.Contains(body, "Reference:") {
		t.Fatalf("unexpected missing-page HTML: %s", body)
	}
}
