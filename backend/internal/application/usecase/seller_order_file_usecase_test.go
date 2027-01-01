package usecase

import (
	"context"
	"encoding/csv"
	"errors"
	"slices"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type sellerFileOrdersFake struct {
	order    *model.Order
	orders   []model.Order
	from, to time.Time
}

func (f *sellerFileOrdersFake) FindBySellerAndID(_ context.Context, sellerID, orderID model.ID) (*model.Order, error) {
	if f.order == nil || f.order.SellerID != sellerID || f.order.ID != orderID {
		return nil, nil
	}
	return f.order, nil
}

func (f *sellerFileOrdersFake) FindBySellerBetween(
	_ context.Context, _ model.ID, from, to time.Time, limit int,
) ([]model.Order, error) {
	f.from, f.to = from, to
	return f.orders[:min(limit, len(f.orders))], nil
}

type slipFake struct{ rendered model.PackingSlip }

func (f *slipFake) RenderPackingSlip(slip model.PackingSlip) ([]byte, error) {
	f.rendered = slip
	return []byte("%PDF"), nil
}

func TestOrderExportWritesOneLinePerProduct(t *testing.T) {
	placed := time.Date(2026, 12, 24, 18, 30, 0, 0, time.UTC) // 01:30 on the 25th in Bangkok
	paid := placed.Add(2 * time.Minute)
	orders := &sellerFileOrdersFake{orders: []model.Order{
		{
			ID: model.NewID(), CreatedAt: placed, PaidAt: &paid,
			Status: model.OrderStatusShipped, PaymentStatus: model.PaymentStatusPaid,
			ShippingAddress: &model.ShippingAddress{
				RecipientName: "=HYPERLINK(1)", Phone: "0812345678", Line1: "99/1 ถนนสุขุมวิท", Province: "กรุงเทพ", PostalCode: "10110",
			},
			Items: []model.CartItem{
				{Name: "Mug", Quantity: 2, PriceSatang: 15005},
				{Name: "Shirt, blue", VariantName: "M", VariantSKU: "+S-M", Quantity: 1, PriceSatang: 30000, BundleDiscountSatang: 1250},
			},
			SubtotalSatang: 60010, DiscountSatang: 1000, ShippingCostSatang: 4000, TotalSatang: 63010, RefundedSatang: 500,
			TrackingCarrier: "Kerry", TrackingNumber: "123456789012345",
			CustomerNote: "=Ring twice",
		},
		{
			ID: model.NewID(), CreatedAt: placed, CustomerName: "Ada", DeliveryAddress: "12 Legacy Road",
			Status: model.OrderStatusRefunded, PaymentStatus: model.PaymentStatusRefunded,
			Items: []model.CartItem{{Name: "Lamp", Quantity: 1, PriceSatang: 9900}}, SubtotalSatang: 9900, TotalSatang: 9900,
		},
	}}
	uc := NewSellerOrderFileUsecase(orders, nil)
	file, err := uc.Export(t.Context(), model.NewID(), "2026-12-25", "2026-12-25")
	if err != nil {
		t.Fatal(err)
	}
	if file.Filename != "orders-2026-12-25-to-2026-12-25.csv" ||
		!orders.from.Equal(time.Date(2026, 12, 24, 17, 0, 0, 0, time.UTC)) || orders.to.Sub(orders.from) != 24*time.Hour {
		t.Fatalf("%s for %s to %s", file.Filename, orders.from, orders.to)
	}
	text, marked := strings.CutPrefix(string(file.Content), "\ufeff")
	rows, err := csv.NewReader(strings.NewReader(text)).ReadAll()
	if err != nil || !marked || len(rows) != 4 {
		t.Fatalf("%d rows, mark %v, err %v", len(rows), marked, err)
	}
	first, second := orders.orders[0].ID.Hex(), orders.orders[1].ID.Hex()
	for i, want := range [][]string{
		orderExportTitles,
		{
			first, "2026-12-25 01:30", "2026-12-25 01:32", "shipped", "paid",
			"'=HYPERLINK(1)", "081-234-5678", "99/1 ถนนสุขุมวิท, กรุงเทพ 10110",
			"Mug", "", "", "2", "150.05", "600.10", "10.00", "40.00", "630.10", "5.00", "Kerry 123456789012345",
			"'=Ring twice", "0.00",
		},
		{
			first, "2026-12-25 01:30", "2026-12-25 01:32", "shipped", "paid",
			"'=HYPERLINK(1)", "081-234-5678", "99/1 ถนนสุขุมวิท, กรุงเทพ 10110",
			"Shirt, blue", "M", "'+S-M", "1", "300.00", "", "", "", "", "", "Kerry 123456789012345", "", "12.50",
		},
		{
			second, "2026-12-25 01:30", "", "refunded", "refunded", "Ada", "", "12 Legacy Road",
			"Lamp", "", "", "1", "99.00", "99.00", "0.00", "0.00", "99.00", "99.00", "", "", "0.00",
		},
	} {
		if !slices.Equal(rows[i], want) {
			t.Errorf("row %d\n got %q\nwant %q", i, rows[i], want)
		}
	}
}

func TestOrderExportRefusesWhatItCannotHold(t *testing.T) {
	orders := &sellerFileOrdersFake{orders: make([]model.Order, model.MaxOrderExport+1)}
	uc := NewSellerOrderFileUsecase(orders, nil)
	if _, err := uc.Export(t.Context(), model.NewID(), "", ""); !errors.Is(err, domain.ErrOrderExportTooLarge) {
		t.Errorf("too many orders: %v", err)
	}
	if _, err := uc.Export(t.Context(), model.NewID(), "2026-12-25", ""); !errors.Is(err, domain.ErrInvalidSalesRange) {
		t.Errorf("half a range: %v", err)
	}
}

func TestPackingSlipIsForAPaidOrderOfTheShop(t *testing.T) {
	seller := model.NewID()
	order := &model.Order{ID: model.NewID(), SellerID: seller}
	slips := &slipFake{}
	uc := NewSellerOrderFileUsecase(&sellerFileOrdersFake{order: order}, slips)
	for _, state := range []struct {
		status, payment string
		want            error
	}{
		{model.OrderStatusPendingPayment, model.PaymentStatusPending, domain.ErrPackingSlipUnavailable},
		{model.OrderStatusCancelled, model.PaymentStatusFailed, domain.ErrPackingSlipUnavailable},
		{model.OrderStatusRefunded, model.PaymentStatusRefunded, domain.ErrPackingSlipUnavailable},
		{model.OrderStatusPaid, model.PaymentStatusPaid, nil},
		{model.OrderStatusShipped, model.PaymentStatusPaid, nil},
	} {
		order.Status, order.PaymentStatus = state.status, state.payment
		file, err := uc.PackingSlip(t.Context(), seller, order.ID, model.ReceiptLanguageThai)
		if !errors.Is(err, state.want) {
			t.Errorf("%s: %v", state.status, err)
		}
		if err == nil && (file.Filename != "packing-slip-"+order.ID.Hex()+".pdf" || slips.rendered.Language != "th") {
			t.Errorf("%s: %+v, %+v", state.status, file, slips.rendered)
		}
	}
	if _, err := uc.PackingSlip(t.Context(), model.NewID(), order.ID, "en"); !errors.Is(err, domain.ErrNotFound) {
		t.Errorf("another shop: %v", err)
	}
}
