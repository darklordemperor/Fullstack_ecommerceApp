package usecase

import (
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestRevenueExcludesUnpaidOrders(t *testing.T) {
	orders := []model.Order{
		{Total: 100, PaymentStatus: model.PaymentStatusPending},
		{Total: 250, PaymentStatus: model.PaymentStatusPaid},
		{Total: 75, PaymentStatus: model.PaymentStatusFailed},
	}
	if revenue := sumOrderTotals(orders); revenue != 250 {
		t.Fatalf("expected paid revenue only, got %.2f", revenue)
	}
}
