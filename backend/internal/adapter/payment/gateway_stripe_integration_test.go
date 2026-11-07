//go:build integration

package payment

import (
	"context"
	"os"
	"strings"
	"testing"
	"time"

	"github.com/stripe/stripe-go/v85"
)

// TestStripeTestModePaymentAndRefund exercises Stripe's real test API. It is
// opt-in because it creates a paid PaymentIntent and a matching refund in the
// configured test account. A live key is rejected before any network request.
func TestStripeTestModePaymentAndRefund(t *testing.T) {
	secretKey := strings.TrimSpace(os.Getenv("STRIPE_TEST_SECRET_KEY"))
	if secretKey == "" {
		t.Skip("STRIPE_TEST_SECRET_KEY is not set")
	}
	if !strings.HasPrefix(secretKey, "sk_test_") {
		t.Fatal("STRIPE_TEST_SECRET_KEY must be a Stripe test-mode key")
	}

	ctx, cancel := context.WithTimeout(t.Context(), 45*time.Second)
	defer cancel()
	checkoutID := "codex-e2e-" + time.Now().UTC().Format("20060102T150405.000000000")
	gateway := NewStripeGateway(secretKey, "pk_test_unused", "whsec_unused")
	intent, err := gateway.CreateIntent(ctx, 10_000, checkoutID, "payment:"+checkoutID)
	if err != nil {
		t.Fatalf("create real test-mode PaymentIntent: %v", err)
	}

	client := stripe.NewClient(secretKey)
	confirmed, err := client.V1PaymentIntents.Confirm(
		ctx,
		intent.Reference,
		&stripe.PaymentIntentConfirmParams{
			PaymentMethod: stripe.String("pm_card_visa"),
			ReturnURL:     stripe.String("https://example.com/payments/return"),
		},
	)
	if err != nil {
		t.Fatalf("confirm real test-mode PaymentIntent: %v", err)
	}
	if confirmed.Status != stripe.PaymentIntentStatusSucceeded {
		t.Fatalf("PaymentIntent status = %s, want succeeded", confirmed.Status)
	}

	refund, err := gateway.CreateRefund(
		ctx,
		intent.Reference,
		confirmed.Amount,
		checkoutID,
		"refund:"+checkoutID,
	)
	if err != nil {
		t.Fatalf("create real test-mode refund: %v", err)
	}
	if refund.Reference == "" || refund.AmountSatang != confirmed.Amount ||
		refund.Currency != string(confirmed.Currency) {
		t.Fatalf("unexpected real test-mode refund: %+v", refund)
	}
}
