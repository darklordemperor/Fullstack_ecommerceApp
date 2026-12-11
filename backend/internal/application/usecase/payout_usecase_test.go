package usecase

import (
	"context"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestSaleEntryMoneyRules(t *testing.T) {
	delivered := time.Date(2026, 12, 1, 10, 0, 0, 0, time.UTC)
	now := delivered.Add(time.Hour)
	order := model.Order{
		ID: model.NewID(), SellerID: model.NewID(), DeliveredAt: &delivered,
		SubtotalSatang: 129_900, SellerDiscountSatang: 10_000, PlatformDiscountSatang: 5_000,
		ShippingCostSatang: 4_000,
	}
	entry := model.SaleEntry(order, 500, 7*24*time.Hour, now)
	// Items exclude only the shop's own discount; the platform pays its coupon.
	if entry.ItemsSatang != 119_900 {
		t.Fatalf("items = %d", entry.ItemsSatang)
	}
	// 5% of 1,199.00 is 59.95 exactly.
	if entry.CommissionSatang != 5_995 {
		t.Fatalf("commission = %d", entry.CommissionSatang)
	}
	if entry.NetSatang != 119_900-5_995+4_000 || entry.ShippingSatang != 4_000 {
		t.Fatalf("net = %d", entry.NetSatang)
	}
	if !entry.AvailableAt.Equal(delivered.Add(7 * 24 * time.Hour)) {
		t.Fatalf("available at = %v", entry.AvailableAt)
	}

	// Rounding is half up on the satang.
	for items, want := range map[int64]int64{10: 1, 9: 0, 30: 2, 1_999: 100} {
		got := model.SaleEntry(model.Order{SubtotalSatang: items}, 500, 0, now).CommissionSatang
		if got != want {
			t.Errorf("commission on %d = %d, want %d", items, got, want)
		}
	}
	if zero := model.SaleEntry(model.Order{SubtotalSatang: 100, SellerDiscountSatang: 200}, 500, 0, now); zero.ItemsSatang != 0 || zero.NetSatang != 0 {
		t.Fatalf("a discount above the subtotal leaves nothing: %+v", zero)
	}
}

func TestPayoutAccountRules(t *testing.T) {
	req := model.PayoutAccountRequest{BankName: " SCB ", AccountName: "Demo Shop", AccountNumber: "123-4-56789-0"}.Normalized()
	if !req.Valid() || req.AccountNumber != "1234567890" || req.BankName != "SCB" {
		t.Fatalf("normalized = %+v valid %v", req, req.Valid())
	}
	for name, bad := range map[string]model.PayoutAccountRequest{
		"short bank":     {BankName: "K", AccountName: "Demo", AccountNumber: "1234567"},
		"short number":   {BankName: "KBank", AccountName: "Demo", AccountNumber: "12345"},
		"letters":        {BankName: "KBank", AccountName: "Demo", AccountNumber: "12345abc"},
		"long number":    {BankName: "KBank", AccountName: "Demo", AccountNumber: "123456789012345678901"},
		"missing holder": {BankName: "KBank", AccountName: " ", AccountNumber: "1234567"},
	} {
		if bad.Normalized().Valid() {
			t.Errorf("%s should be invalid", name)
		}
	}
	masked := model.PayoutAccount{AccountNumber: "1234567890"}.Masked()
	if masked.AccountNumberMasked != "••••7890" {
		t.Fatalf("masked = %q", masked.AccountNumberMasked)
	}
	if !(model.PayoutRequest{AmountSatang: 1, Reference: "TRF"}).Valid() ||
		(model.PayoutRequest{AmountSatang: 0, Reference: "TRF-1"}).Valid() ||
		(model.PayoutRequest{AmountSatang: 10, Reference: "ab"}).Valid() {
		t.Fatal("payout request validation")
	}
}

func TestRecordRefundReversesTheSaleOnce(t *testing.T) {
	ledger := &ledgerFake{}
	delivered := time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC)
	order := model.Order{
		ID: model.NewID(), SellerID: model.NewID(), Status: model.OrderStatusRefunded,
		SubtotalSatang: 100_000, DeliveredAt: &delivered,
	}
	uc := NewSellerPayoutUsecase(ledger, nil, nil, ordersFake{order: order}, nil, 500, 0)

	// The sale was never booked (delivered before the ledger): the refund
	// books it first, then the reversal.
	if err := uc.RecordRefund(context.Background(), order.ID); err != nil {
		t.Fatal(err)
	}
	if err := uc.RecordRefund(context.Background(), order.ID); err != nil {
		t.Fatal(err)
	}
	if len(ledger.entries) != 2 || ledger.entries[1].Kind != model.LedgerKindRefundReversal ||
		ledger.entries[1].NetSatang != -95_000 {
		t.Fatalf("entries = %+v", ledger.entries)
	}
}

func TestRecordRefundReversesOnlyAPartialRefundsShare(t *testing.T) {
	ledger := &ledgerFake{}
	delivered := time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC)
	// 1,000.00 of items with 100.00 off from the shop; half the items (by
	// value) came back and were refunded.
	order := model.Order{
		ID: model.NewID(), SellerID: model.NewID(), Status: model.OrderStatusDelivered,
		SubtotalSatang: 100_000, SellerDiscountSatang: 10_000, ShippingCostSatang: 5_000,
		DeliveredAt: &delivered, RefundedSatang: 45_000, RefundedItemsSatang: 50_000,
	}
	uc := NewSellerPayoutUsecase(ledger, nil, nil, ordersFake{order: order}, nil, 500, 0)
	if err := uc.RecordRefund(context.Background(), order.ID); err != nil {
		t.Fatal(err)
	}
	if len(ledger.entries) != 2 {
		t.Fatalf("entries = %+v", ledger.entries)
	}
	sale, reversal := ledger.entries[0], ledger.entries[1]
	// Sale: 900.00 of items, 45.00 commission, 50.00 shipping.
	if sale.ItemsSatang != 90_000 || sale.CommissionSatang != 4_500 || sale.ShippingSatang != 5_000 {
		t.Fatalf("sale = %+v", sale)
	}
	// Reversal: 500.00 less its 50.00 share of the discount, 5% of that as
	// commission, shipping kept.
	if reversal.Kind != model.LedgerKindRefundReversal || reversal.ItemsSatang != -45_000 ||
		reversal.CommissionSatang != -2_250 || reversal.ShippingSatang != 0 || reversal.NetSatang != -42_750 {
		t.Fatalf("reversal = %+v", reversal)
	}
}

func TestRecordRefundIgnoresOrdersWithoutARefund(t *testing.T) {
	ledger := &ledgerFake{}
	order := model.Order{ID: model.NewID(), SellerID: model.NewID(), Status: model.OrderStatusDelivered, SubtotalSatang: 1_000}
	uc := NewSellerPayoutUsecase(ledger, nil, nil, ordersFake{order: order}, nil, 500, 0)
	if err := uc.RecordRefund(context.Background(), order.ID); err != nil || len(ledger.entries) != 0 {
		t.Fatalf("entries = %+v, %v", ledger.entries, err)
	}
}

func TestBackfillIsIdempotent(t *testing.T) {
	delivered := time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC)
	orders := []model.Order{
		{ID: model.NewID(), SellerID: model.NewID(), Status: model.OrderStatusDelivered, SubtotalSatang: 1_000, DeliveredAt: &delivered},
		{ID: model.NewID(), SellerID: model.NewID(), Status: model.OrderStatusRefunded, SubtotalSatang: 2_000, DeliveredAt: &delivered},
	}
	ledger := &ledgerFake{}
	uc := NewSellerPayoutUsecase(ledger, nil, nil, ordersFake{settled: orders}, nil, 500, 0)
	for run := 0; run < 2; run++ {
		booked, err := uc.Backfill(context.Background())
		if err != nil {
			t.Fatal(err)
		}
		if want := []int{2, 0}[run]; booked != want {
			t.Fatalf("run %d booked %d, want %d", run, booked, want)
		}
	}
	if len(ledger.entries) != 3 {
		t.Fatalf("two sales and one reversal expected, got %+v", ledger.entries)
	}
}

func TestSaveAccountRejectsInvalidInput(t *testing.T) {
	uc := NewSellerPayoutUsecase(nil, nil, &accountsFake{}, nil, nil, 500, 0)
	if _, err := uc.SaveAccount(context.Background(), model.NewID(),
		model.PayoutAccountRequest{BankName: "K", AccountName: "Shop", AccountNumber: "1"}); !errors.Is(err, domain.ErrInvalidPayoutAccount) {
		t.Fatalf("err = %v", err)
	}
	masked, err := uc.SaveAccount(context.Background(), model.NewID(),
		model.PayoutAccountRequest{BankName: "Kasikornbank", AccountName: "Shop", AccountNumber: "0012345678"})
	if err != nil || masked.AccountNumberMasked != "••••5678" {
		t.Fatalf("masked = %+v, err %v", masked, err)
	}
}

type ledgerFake struct {
	domain.SellerLedgerRepository
	entries []model.SellerLedgerEntry
}

func (f *ledgerFake) Append(_ context.Context, entry *model.SellerLedgerEntry) (bool, error) {
	for _, existing := range f.entries {
		if !entry.OrderID.IsZero() && existing.OrderID == entry.OrderID && existing.Kind == entry.Kind {
			return false, nil
		}
	}
	f.entries = append(f.entries, *entry)
	return true, nil
}

func (f *ledgerFake) FindSale(_ context.Context, orderID model.ID) (*model.SellerLedgerEntry, error) {
	for i := range f.entries {
		if f.entries[i].OrderID == orderID && f.entries[i].Kind == model.LedgerKindSale {
			return &f.entries[i], nil
		}
	}
	return nil, nil
}

type ordersFake struct {
	order   model.Order
	settled []model.Order
}

func (f ordersFake) FindByID(_ context.Context, id model.ID) (*model.Order, error) {
	for _, order := range append([]model.Order{f.order}, f.settled...) {
		if order.ID == id {
			return &order, nil
		}
	}
	return nil, nil
}

func (f ordersFake) FindSettledAfter(_ context.Context, after model.ID, _ int) ([]model.Order, error) {
	if !after.IsZero() {
		return nil, nil
	}
	return f.settled, nil
}

type accountsFake struct {
	domain.PayoutAccountRepository
	saved *model.PayoutAccount
}

func (f *accountsFake) Save(_ context.Context, account *model.PayoutAccount) error {
	f.saved = account
	return nil
}
