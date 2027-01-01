package handler

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type emptySalesReport struct{}

func (emptySalesReport) OrderSalesByDay(context.Context, model.SalesWindow) ([]model.SalesOrderDay, error) {
	return nil, nil
}

func (emptySalesReport) TopSellers(context.Context, model.SalesWindow, int) ([]model.SalesTopSeller, error) {
	return nil, nil
}

func (emptySalesReport) TopProducts(context.Context, model.SalesWindow, int) ([]model.SalesTopProduct, error) {
	return nil, nil
}

func (emptySalesReport) CancelledOrdersByDay(context.Context, model.SalesWindow) ([]model.SalesCountDay, error) {
	return nil, nil
}

func (emptySalesReport) CancelReasons(context.Context, model.SalesWindow) ([]model.CancelReasonOrders, error) {
	return []model.CancelReasonOrders{}, nil
}

func (emptySalesReport) Points(context.Context, model.SalesWindow, time.Time) (model.SalesPoints, error) {
	return model.SalesPoints{}, nil
}

func (emptySalesReport) CompletedRefundsByDay(context.Context, model.SalesWindow) ([]model.SalesRefundDay, error) {
	return nil, nil
}

func (emptySalesReport) CommissionByDay(context.Context, model.SalesWindow) ([]model.SalesCommissionDay, error) {
	return nil, nil
}

func (emptySalesReport) ShopReturns(context.Context, model.SalesWindow) ([]model.SalesShopReturns, error) {
	return nil, nil
}

func TestAdminSalesHandlerReport(t *testing.T) {
	router := gin.New()
	router.GET("/admin/sales", NewAdminSalesHandler(usecase.NewAdminSalesUsecase(emptySalesReport{})).Report)

	cases := []struct {
		query  string
		status int
		code   string
	}{
		{"?from=2026-12-01&to=2026-12-07", http.StatusOK, ""},
		{"", http.StatusOK, ""},
		{"?from=2026-12-07&to=2026-12-01", http.StatusBadRequest, "invalid_sales_range"},
		{"?from=2025-01-01&to=2026-12-01", http.StatusBadRequest, "invalid_sales_range"},
		{"?from=2026-12-01", http.StatusBadRequest, "invalid_sales_range"},
	}
	for _, tc := range cases {
		recorder := httptest.NewRecorder()
		router.ServeHTTP(recorder, httptest.NewRequest(http.MethodGet, "/admin/sales"+tc.query, nil))
		if recorder.Code != tc.status {
			t.Fatalf("%s: status = %d, body %s", tc.query, recorder.Code, recorder.Body)
		}
		var body struct {
			Code string                 `json:"code"`
			Data model.AdminSalesReport `json:"data"`
		}
		if err := json.Unmarshal(recorder.Body.Bytes(), &body); err != nil {
			t.Fatal(err)
		}
		if body.Code != tc.code {
			t.Fatalf("%s: code = %q", tc.query, body.Code)
		}
		if tc.query == "?from=2026-12-01&to=2026-12-07" && (len(body.Data.Daily) != 7 || body.Data.From != "2026-12-01") {
			t.Fatalf("report = %+v", body.Data)
		}
	}
}
