package usecase

import (
	"context"
	"fmt"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type receiptOrders interface {
	FindByCustomerAndID(ctx context.Context, customerID, orderID model.ID) (*model.Order, error)
}

// ReceiptUsecase renders a customer's receipt for a paid order.
type ReceiptUsecase struct {
	orders   receiptOrders
	renderer domain.ReceiptRenderer
	now      func() time.Time
}

func NewReceiptUsecase(orders receiptOrders, renderer domain.ReceiptRenderer) *ReceiptUsecase {
	return &ReceiptUsecase{orders: orders, renderer: renderer, now: func() time.Time { return time.Now().UTC() }}
}

// CustomerReceipt renders the receipt of one of the customer's own orders.
// Another customer's order is not found; an unpaid or cancelled order has
// no receipt (ErrReceiptUnavailable).
func (u *ReceiptUsecase) CustomerReceipt(
	ctx context.Context,
	customerID, orderID model.ID,
	language string,
) (*model.ReceiptDocument, error) {
	if language != model.ReceiptLanguageThai {
		language = model.ReceiptLanguageEnglish
	}
	order, err := u.orders.FindByCustomerAndID(ctx, customerID, orderID)
	if err != nil {
		return nil, err
	}
	if order == nil {
		return nil, domain.ErrNotFound
	}
	if !order.HasReceipt() {
		return nil, domain.ErrReceiptUnavailable
	}
	content, err := u.renderer.RenderReceipt(model.Receipt{Order: *order, Language: language, IssuedAt: u.now()})
	if err != nil {
		return nil, fmt.Errorf("render receipt: %w", err)
	}
	return &model.ReceiptDocument{
		Filename:    "receipt-" + order.ID.Hex() + ".pdf",
		ContentType: "application/pdf",
		Content:     content,
	}, nil
}
