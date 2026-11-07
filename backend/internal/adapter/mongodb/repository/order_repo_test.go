package repository

import (
	"math"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestSellerPublicMetricsUsePaidOrderFulfillmentFacts(t *testing.T) {
	t.Parallel()
	created := time.Date(2026, time.July, 23, 0, 0, 0, 0, time.UTC)
	shippedFast := created.Add(12 * time.Hour)
	shippedSlow := created.Add(72 * time.Hour)
	metrics := sellerPublicMetricsFromOrders([]model.Order{
		{
			Status: model.OrderStatusShipped, CreatedAt: created,
			ShippedAt: &shippedFast,
			Items:     []model.CartItem{{Quantity: 2}},
		},
		{
			Status: model.OrderStatusDelivered, CreatedAt: created,
			ShippedAt: &shippedSlow,
			Items:     []model.CartItem{{Quantity: 3}},
		},
		{
			Status: model.OrderStatusPaid, CreatedAt: created,
			Items: []model.CartItem{{Quantity: 1}},
		},
	})

	if metrics.UnitsSold != 6 {
		t.Fatalf("expected six sold units, got %d", metrics.UnitsSold)
	}
	if math.Abs(metrics.ResponseRate-(200.0/3.0)) > 0.001 {
		t.Fatalf("unexpected response rate: %f", metrics.ResponseRate)
	}
	if metrics.OnTimeShippingRate != 50 {
		t.Fatalf("unexpected on-time shipping rate: %f", metrics.OnTimeShippingRate)
	}
	if metrics.AverageShipHours != 42 {
		t.Fatalf("unexpected average ship hours: %f", metrics.AverageShipHours)
	}
}
