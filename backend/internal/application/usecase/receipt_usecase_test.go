package usecase

import (
	"context"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type receiptOrdersStub struct {
	order *model.Order
	err   error
}

func (s receiptOrdersStub) FindByCustomerAndID(_ context.Context, customerID, orderID model.ID) (*model.Order, error) {
	if s.err != nil || s.order == nil || s.order.CustomerID != customerID || s.order.ID != orderID {
		return nil, s.err
	}
	return s.order, nil
}

type receiptRendererStub struct {
	got model.Receipt
	err error
}

func (s *receiptRendererStub) RenderReceipt(receipt model.Receipt) ([]byte, error) {
	s.got = receipt
	return []byte("%PDF-1.7"), s.err
}

func TestCustomerReceipt(t *testing.T) {
	customer, other := model.NewID(), model.NewID()
	issued := time.Date(2026, 12, 6, 8, 0, 0, 0, time.UTC)
	paidOrder := func(paymentStatus string) *model.Order {
		return &model.Order{ID: model.NewID(), CustomerID: customer, PaymentStatus: paymentStatus}
	}

	tests := []struct {
		name         string
		order        *model.Order
		customer     model.ID
		language     string
		wantErr      error
		wantLanguage string
	}{
		{name: "paid order in Thai", order: paidOrder(model.PaymentStatusPaid), customer: customer,
			language: "th", wantLanguage: model.ReceiptLanguageThai},
		{name: "refunded order keeps its receipt", order: paidOrder(model.PaymentStatusRefunded), customer: customer,
			language: "en", wantLanguage: model.ReceiptLanguageEnglish},
		{name: "unknown language falls back to English", order: paidOrder(model.PaymentStatusPaid), customer: customer,
			language: "", wantLanguage: model.ReceiptLanguageEnglish},
		{name: "unpaid order has no receipt", order: paidOrder(model.PaymentStatusPending), customer: customer,
			wantErr: domain.ErrReceiptUnavailable},
		{name: "failed payment has no receipt", order: paidOrder(model.PaymentStatusFailed), customer: customer,
			wantErr: domain.ErrReceiptUnavailable},
		{name: "another customer's order is not found", order: paidOrder(model.PaymentStatusPaid), customer: other,
			wantErr: domain.ErrNotFound},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			renderer := &receiptRendererStub{}
			uc := NewReceiptUsecase(receiptOrdersStub{order: test.order}, renderer)
			uc.now = func() time.Time { return issued }

			document, err := uc.CustomerReceipt(context.Background(), test.customer, test.order.ID, test.language)
			if !errors.Is(err, test.wantErr) {
				t.Fatalf("err = %v, want %v", err, test.wantErr)
			}
			if test.wantErr != nil {
				return
			}
			if document.Filename != "receipt-"+test.order.ID.Hex()+".pdf" || document.ContentType != "application/pdf" {
				t.Fatalf("document = %s %s", document.Filename, document.ContentType)
			}
			if renderer.got.Language != test.wantLanguage || !renderer.got.IssuedAt.Equal(issued) ||
				renderer.got.Order.ID != test.order.ID {
				t.Fatalf("rendered %+v", renderer.got)
			}
		})
	}
}

func TestCustomerReceiptReportsRenderFailures(t *testing.T) {
	customer := model.NewID()
	order := &model.Order{ID: model.NewID(), CustomerID: customer, PaymentStatus: model.PaymentStatusPaid}
	uc := NewReceiptUsecase(receiptOrdersStub{order: order}, &receiptRendererStub{err: errors.New("boom")})
	if _, err := uc.CustomerReceipt(context.Background(), customer, order.ID, "en"); err == nil {
		t.Fatal("expected the render error")
	}
}
