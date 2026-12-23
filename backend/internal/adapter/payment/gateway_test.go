package payment

import (
	"context"
	"encoding/json"
	"errors"
	"testing"

	"ecommerce/backend/internal/adapter/resilience"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"github.com/stripe/stripe-go/v85"
	"github.com/stripe/stripe-go/v85/webhook"
)

func TestStripeGatewayCreateIntentBuildsIdempotentRequest(t *testing.T) {
	ctx := context.Background()
	gateway := NewStripeGateway("sk_test_unused", "pk_test_value", "whsec_unused")
	gateway.createIntent = func(gotCtx context.Context, params *stripe.PaymentIntentCreateParams) (*stripe.PaymentIntent, error) {
		if gotCtx != ctx {
			t.Fatal("request context was not propagated")
		}
		if params.Amount == nil || *params.Amount != 25_900 ||
			params.Currency == nil || *params.Currency != string(stripe.CurrencyTHB) {
			t.Fatalf("unexpected payment amount or currency: %+v", params)
		}
		if params.Metadata["checkout_id"] != "checkout-42" {
			t.Fatalf("missing checkout metadata: %+v", params.Metadata)
		}
		if params.IdempotencyKey == nil || *params.IdempotencyKey != "payment:checkout-42" {
			t.Fatalf("missing idempotency key: %+v", params.IdempotencyKey)
		}
		return &stripe.PaymentIntent{
			ID: "pi_test_42", ClientSecret: "pi_test_42_secret", Status: stripe.PaymentIntentStatusRequiresPaymentMethod,
		}, nil
	}

	result, err := gateway.CreateIntent(ctx, 25_900, "checkout-42", "payment:checkout-42")
	if err != nil {
		t.Fatalf("create intent: %v", err)
	}
	if result.Reference != "pi_test_42" || result.ClientSecret != "pi_test_42_secret" {
		t.Fatalf("unexpected payment intent projection: %+v", result)
	}
}

func TestStripeGatewayCreateRefundBuildsIdempotentRequest(t *testing.T) {
	ctx := context.Background()
	gateway := NewStripeGateway("sk_test_unused", "pk_test_unused", "whsec_unused")
	gateway.createRefund = func(gotCtx context.Context, params *stripe.RefundCreateParams) (*stripe.Refund, error) {
		if gotCtx != ctx {
			t.Fatal("request context was not propagated")
		}
		if params.Amount == nil || *params.Amount != 19_900 ||
			params.PaymentIntent == nil || *params.PaymentIntent != "pi_paid_42" {
			t.Fatalf("unexpected refund target: %+v", params)
		}
		if params.Metadata["refund_request_id"] != "refund-request-42" {
			t.Fatalf("missing refund metadata: %+v", params.Metadata)
		}
		if params.IdempotencyKey == nil || *params.IdempotencyKey != "refund:refund-request-42" {
			t.Fatalf("missing idempotency key: %+v", params.IdempotencyKey)
		}
		return &stripe.Refund{
			ID: "re_test_42", Amount: 19_900, Currency: stripe.CurrencyTHB,
			Status: stripe.RefundStatusPending,
		}, nil
	}

	result, err := gateway.CreateRefund(
		ctx, "pi_paid_42", 19_900, "refund-request-42", "refund:refund-request-42",
	)
	if err != nil {
		t.Fatalf("create refund: %v", err)
	}
	if result.Reference != "re_test_42" || result.Status != "pending" ||
		result.AmountSatang != 19_900 || result.Currency != "thb" {
		t.Fatalf("unexpected refund projection: %+v", result)
	}
}

func TestStripeGatewayRetrievesExistingRefund(t *testing.T) {
	ctx := context.Background()
	gateway := NewStripeGateway("sk_test_unused", "pk_test_unused", "whsec_unused")
	gateway.getRefund = func(
		gotCtx context.Context,
		id string,
		params *stripe.RefundRetrieveParams,
	) (*stripe.Refund, error) {
		if gotCtx != ctx || id != "re_test_42" || params != nil {
			t.Fatalf("unexpected retrieve request: ctx=%v id=%q params=%+v", gotCtx, id, params)
		}
		return &stripe.Refund{
			ID: "re_test_42", PaymentIntent: &stripe.PaymentIntent{ID: "pi_paid_42"},
			Amount: 19_900, Currency: stripe.CurrencyTHB, Status: stripe.RefundStatusSucceeded,
		}, nil
	}

	result, err := gateway.GetRefund(ctx, "re_test_42")
	if err != nil {
		t.Fatalf("retrieve refund: %v", err)
	}
	if result.Reference != "re_test_42" || result.PaymentReference != "pi_paid_42" ||
		result.Status != model.RefundProviderStatusSucceeded || result.AmountSatang != 19_900 {
		t.Fatalf("unexpected refund projection: %+v", result)
	}
}

func TestStripeGatewayWrapsProviderErrors(t *testing.T) {
	gateway := NewStripeGateway("sk_test_unused", "pk_test_unused", "whsec_unused")
	gateway.createRefund = func(context.Context, *stripe.RefundCreateParams) (*stripe.Refund, error) {
		return nil, errors.New("provider unavailable")
	}
	_, err := gateway.CreateRefund(context.Background(), "pi_test", 100, "request", "key")
	if err == nil || err.Error() != "create stripe refund: provider unavailable" {
		t.Fatalf("unexpected wrapped error: %v", err)
	}
}

func TestStripeGatewayParsesSignedRefundWebhook(t *testing.T) {
	secret := "whsec_refund_test"
	gateway := NewStripeGateway("sk_test_unused", "pk_test_unused", secret)
	payload := signedStripePayload(t, secret, map[string]any{
		"id": "evt_refund_42", "object": "event", "type": "refund.updated", "api_version": stripe.APIVersion,
		"data": map[string]any{"object": map[string]any{
			"id": "re_test_42", "object": "refund", "amount": 19_900, "currency": "thb",
			"payment_intent": "pi_paid_42", "status": "succeeded",
			"metadata": map[string]string{"refund_request_id": "refund-request-42"},
		}},
	})

	event, err := gateway.ParseWebhook(payload.Payload, payload.Header)
	if err != nil {
		t.Fatalf("parse refund webhook: %v", err)
	}
	if event.ID != "evt_refund_42" || event.Kind != domain.ProviderWebhookKindRefund || event.Refund == nil {
		t.Fatalf("unexpected webhook envelope: %+v", event)
	}
	refund := event.Refund
	if refund.RefundRequestID != "refund-request-42" || refund.Reference != "re_test_42" ||
		refund.PaymentReference != "pi_paid_42" || refund.Status != "succeeded" ||
		refund.AmountSatang != 19_900 || refund.Currency != "thb" {
		t.Fatalf("unexpected refund event: %+v", refund)
	}
}

func TestStripeGatewayParsesFailedRefundWebhook(t *testing.T) {
	secret := "whsec_refund_failed_test"
	gateway := NewStripeGateway("sk_test_unused", "pk_test_unused", secret)
	payload := signedStripePayload(t, secret, map[string]any{
		"id": "evt_refund_failed", "object": "event", "type": "refund.failed", "api_version": stripe.APIVersion,
		"data": map[string]any{"object": map[string]any{
			"id": "re_failed_42", "object": "refund", "amount": 19_900, "currency": "thb",
			"payment_intent": "pi_paid_42", "status": "failed", "failure_reason": "lost_or_stolen_card",
			"metadata": map[string]string{"refund_request_id": "refund-request-42"},
		}},
	})

	event, err := gateway.ParseWebhook(payload.Payload, payload.Header)
	if err != nil {
		t.Fatalf("parse failed refund webhook: %v", err)
	}
	if event.Refund == nil || event.Refund.Status != "failed" ||
		event.Refund.FailureReason != "lost_or_stolen_card" {
		t.Fatalf("unexpected failed refund event: %+v", event)
	}
}

func TestStripeGatewayRejectsInvalidWebhookSignature(t *testing.T) {
	gateway := NewStripeGateway("sk_test_unused", "pk_test_unused", "whsec_expected")
	if _, err := gateway.ParseWebhook([]byte(`{"id":"evt_invalid"}`), "t=1,v1=invalid"); err == nil {
		t.Fatal("invalid signature should be rejected")
	}
}

func signedStripePayload(t *testing.T, secret string, value any) *webhook.SignedPayload {
	t.Helper()
	payload, err := json.Marshal(value)
	if err != nil {
		t.Fatalf("marshal webhook fixture: %v", err)
	}
	return webhook.GenerateTestSignedPayload(&webhook.UnsignedPayload{
		Payload: payload, Secret: secret,
	})
}

var (
	_ domain.PaymentGateway = (*StripeGateway)(nil)
	_ domain.RefundGateway  = (*StripeGateway)(nil)
	_ domain.PaymentGateway = (*MockGateway)(nil)
	_ domain.RefundGateway  = (*MockGateway)(nil)
)

func TestStripeGatewayCancelIntentFollowsTheIntentStatus(t *testing.T) {
	tests := []struct {
		status     stripe.PaymentIntentStatus
		wantCancel bool
		wantErr    error
	}{
		{status: stripe.PaymentIntentStatusRequiresPaymentMethod, wantCancel: true},
		{status: stripe.PaymentIntentStatusRequiresAction, wantCancel: true},
		{status: stripe.PaymentIntentStatusCanceled},
		{status: stripe.PaymentIntentStatusProcessing, wantErr: domain.ErrPaymentInProgress},
		{status: stripe.PaymentIntentStatusSucceeded, wantErr: domain.ErrPaymentInProgress},
		{status: stripe.PaymentIntentStatusRequiresCapture, wantErr: domain.ErrPaymentInProgress},
	}
	for _, tt := range tests {
		t.Run(string(tt.status), func(t *testing.T) {
			gateway := NewStripeGateway("sk_test_unused", "pk_test_unused", "whsec_unused")
			gateway.getIntent = func(_ context.Context, id string, _ *stripe.PaymentIntentRetrieveParams) (*stripe.PaymentIntent, error) {
				if id != "pi_test_cancel" {
					t.Fatalf("unexpected intent id %q", id)
				}
				return &stripe.PaymentIntent{ID: id, Status: tt.status}, nil
			}
			cancelled := false
			gateway.cancelIntent = func(_ context.Context, id string, params *stripe.PaymentIntentCancelParams) (*stripe.PaymentIntent, error) {
				if params.CancellationReason == nil ||
					*params.CancellationReason != string(stripe.PaymentIntentCancellationReasonRequestedByCustomer) {
					t.Fatalf("missing cancellation reason: %+v", params)
				}
				cancelled = true
				return &stripe.PaymentIntent{ID: id, Status: stripe.PaymentIntentStatusCanceled}, nil
			}

			err := gateway.CancelIntent(context.Background(), "pi_test_cancel")
			if !errors.Is(err, tt.wantErr) {
				t.Fatalf("expected %v, got %v", tt.wantErr, err)
			}
			if cancelled != tt.wantCancel {
				t.Fatalf("cancel called=%v, want %v", cancelled, tt.wantCancel)
			}
		})
	}
}

func TestStripeGatewayCancelIntentWrapsProviderErrors(t *testing.T) {
	gateway := NewStripeGateway("sk_test_unused", "pk_test_unused", "whsec_unused")
	gateway.getIntent = func(context.Context, string, *stripe.PaymentIntentRetrieveParams) (*stripe.PaymentIntent, error) {
		return nil, errors.New("provider unavailable")
	}
	err := gateway.CancelIntent(context.Background(), "pi_test")
	if err == nil || err.Error() != "retrieve stripe payment intent: provider unavailable" {
		t.Fatalf("unexpected wrapped error: %v", err)
	}
}

func TestStripeGatewayStopsCallingAFailingStripe(t *testing.T) {
	gateway := NewStripeGateway("sk_test_unused", "pk_test_unused", "whsec_unused")
	calls := 0
	gateway.createIntent = func(context.Context, *stripe.PaymentIntentCreateParams) (*stripe.PaymentIntent, error) {
		calls++
		return nil, errors.New("dial tcp api.stripe.com: i/o timeout")
	}
	gateway.guard(resilience.NewBreaker("stripe-test", stripeBreakerThreshold, stripeOpenFor))
	for range stripeBreakerThreshold {
		if _, err := gateway.CreateIntent(context.Background(), 1000, "checkout", "key"); err == nil {
			t.Fatal("a network failure was reported as success")
		}
	}
	_, err := gateway.CreateIntent(context.Background(), 1000, "checkout", "key")
	if !errors.Is(err, domain.ErrPaymentProviderUnavailable) {
		t.Fatalf("after %d failures: %v, want ErrPaymentProviderUnavailable", stripeBreakerThreshold, err)
	}
	if calls != stripeBreakerThreshold {
		t.Fatalf("%d calls reached Stripe, want %d: an open circuit must not call it", calls, stripeBreakerThreshold)
	}
}

func TestStripeDeclinesAndCancellationsDoNotOpenTheCircuit(t *testing.T) {
	declined := &stripe.Error{HTTPStatusCode: 402, Code: stripe.ErrorCodeCardDeclined}
	if providerFailure(declined) || providerFailure(&stripe.Error{HTTPStatusCode: 400}) {
		t.Fatal("a declined card or bad request counted as Stripe failing")
	}
	if providerFailure(context.Canceled) {
		t.Fatal("the caller cancelling counted as Stripe failing")
	}
	if !providerFailure(&stripe.Error{HTTPStatusCode: 503}) || !providerFailure(&stripe.Error{HTTPStatusCode: 429}) ||
		!providerFailure(context.DeadlineExceeded) {
		t.Fatal("5xx, rate limiting and timeouts must count")
	}
}

func TestStripeGatewayFindPaymentReportsOnlyCompletedPayments(t *testing.T) {
	for status, found := range map[stripe.PaymentIntentStatus]bool{
		stripe.PaymentIntentStatusSucceeded:             true,
		stripe.PaymentIntentStatusProcessing:            false,
		stripe.PaymentIntentStatusRequiresPaymentMethod: false,
		stripe.PaymentIntentStatusCanceled:              false,
	} {
		gateway := NewStripeGateway("sk_test_x", "pk_test_x", "whsec_x")
		gateway.getIntent = func(_ context.Context, id string, _ *stripe.PaymentIntentRetrieveParams) (*stripe.PaymentIntent, error) {
			return &stripe.PaymentIntent{
				ID: id, Status: status, Amount: 39800, AmountReceived: 39800, Currency: stripe.CurrencyTHB,
			}, nil
		}
		payment, err := gateway.FindPayment(context.Background(), "pi_test")
		if err != nil || (payment != nil) != found {
			t.Fatalf("%s: payment=%+v err=%v", status, payment, err)
		}
		if found && (payment.Status != "paid" || payment.AmountSatang != 39800 || payment.Currency != "thb") {
			t.Fatalf("payment = %+v", payment)
		}
	}
}
