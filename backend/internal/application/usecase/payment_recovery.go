package usecase

import (
	"context"
	"fmt"
	"log/slog"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// recoverPayment settles a checkout whose webhook never arrived. It asks the
// provider itself what became of the payment, so the answer is as trustworthy
// as a signed event, and applies it with the webhook's own checks. It reports
// whether the checkout is settled now; a payment still processing is not. A
// webhook that arrives later finds the checkout paid and changes nothing.
func (u *PaymentUsecase) recoverPayment(ctx context.Context, reference string) (bool, error) {
	payment, err := u.gateway.FindPayment(ctx, reference)
	if err != nil {
		return false, fmt.Errorf("ask the provider about a payment in progress: %w", err)
	}
	if payment == nil || payment.Status != model.PaymentStatusPaid {
		return false, nil
	}
	settled := ""
	err = u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		var err error
		settled, err = u.applyPaymentEvent(txCtx, payment)
		return err
	})
	if settled == PaymentResultPaid {
		settled = PaymentResultRecovered
	}
	u.reportResult(settled, err)
	if err != nil {
		return false, fmt.Errorf("settle a payment without its webhook: %w", err)
	}
	if settled == PaymentResultRecovered {
		slog.WarnContext(ctx, "payment settled without its webhook; check the provider's webhook deliveries",
			"payment_reference", reference)
	}
	return true, nil
}

// applyPaymentEvent applies what the provider said about one payment to its
// checkout, inside the caller's transaction, and returns the settled result.
func (u *PaymentUsecase) applyPaymentEvent(
	ctx context.Context,
	payment *domain.PaymentEvent,
) (string, error) {
	checkout, err := u.checkouts.FindByPaymentReference(ctx, payment.Reference)
	if err != nil {
		return "", err
	}
	if checkout == nil {
		return "", ErrPaymentNotFound
	}
	if payment.AmountSatang != checkout.TotalSatang || payment.Currency != "thb" {
		return "", ErrPaymentMismatch
	}
	return settledBy(checkout.PaymentStatus, payment.Status),
		u.applyPaymentStatusInTransaction(ctx, checkout, payment.Status)
}
