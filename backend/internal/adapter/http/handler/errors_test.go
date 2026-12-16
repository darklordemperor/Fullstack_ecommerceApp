package handler

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"testing"

	"ecommerce/backend/internal/domain"
	"github.com/gin-gonic/gin"
)

func TestRespondErrorMapsStockReservationConflicts(t *testing.T) {
	for _, err := range []error{
		domain.ErrStockReservationExpired,
		domain.ErrStockReservationState,
	} {
		t.Run(err.Error(), func(t *testing.T) {
			recorder := httptest.NewRecorder()
			context, _ := gin.CreateTestContext(recorder)
			context.Request = httptest.NewRequest(http.MethodPost, "/payments/mock/confirm", nil)

			respondError(context, err)

			if recorder.Code != http.StatusConflict {
				t.Fatalf("status = %d, want %d", recorder.Code, http.StatusConflict)
			}
			var response struct {
				Code string `json:"code"`
			}
			if decodeErr := json.Unmarshal(recorder.Body.Bytes(), &response); decodeErr != nil {
				t.Fatalf("decode response: %v", decodeErr)
			}
			if response.Code != "conflict" {
				t.Fatalf("code = %q, want conflict", response.Code)
			}
		})
	}
}

func TestRespondErrorMapsAnUnavailablePaymentProviderTo503(t *testing.T) {
	recorder := httptest.NewRecorder()
	context, _ := gin.CreateTestContext(recorder)
	context.Request = httptest.NewRequest(http.MethodPost, "/cart/checkout", nil)

	respondError(context, fmt.Errorf("create stripe intent: %w", domain.ErrPaymentProviderUnavailable))

	if recorder.Code != http.StatusServiceUnavailable || recorder.Header().Get("Retry-After") != "30" {
		t.Fatalf("status %d, Retry-After %q", recorder.Code, recorder.Header().Get("Retry-After"))
	}
	var response struct {
		Code string `json:"code"`
	}
	if err := json.Unmarshal(recorder.Body.Bytes(), &response); err != nil || response.Code != "payment_provider_unavailable" {
		t.Fatalf("body %s", recorder.Body.String())
	}
}
