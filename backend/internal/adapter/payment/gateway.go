package payment

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"sync"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"github.com/stripe/stripe-go/v85"
	"github.com/stripe/stripe-go/v85/webhook"
)

type StripeGateway struct {
	publishableKey string
	webhookSecret  string
	createIntent   func(context.Context, *stripe.PaymentIntentCreateParams) (*stripe.PaymentIntent, error)
	createRefund   func(context.Context, *stripe.RefundCreateParams) (*stripe.Refund, error)
	getRefund      func(context.Context, string, *stripe.RefundRetrieveParams) (*stripe.Refund, error)
}

func NewStripeGateway(secretKey, publishableKey, webhookSecret string) *StripeGateway {
	client := stripe.NewClient(secretKey)
	return &StripeGateway{
		publishableKey: publishableKey,
		webhookSecret:  webhookSecret,
		createIntent:   client.V1PaymentIntents.Create,
		createRefund:   client.V1Refunds.Create,
		getRefund:      client.V1Refunds.Retrieve,
	}
}

func (g *StripeGateway) GetRefund(
	ctx context.Context,
	providerRefundID string,
) (*domain.RefundResult, error) {
	result, err := g.getRefund(ctx, providerRefundID, nil)
	if err != nil {
		return nil, fmt.Errorf("retrieve stripe refund: %w", err)
	}
	return refundResult(result), nil
}

func (g *StripeGateway) Provider() string       { return "stripe" }
func (g *StripeGateway) PublishableKey() string { return g.publishableKey }
func (g *StripeGateway) IsMock() bool           { return false }

func (g *StripeGateway) CreateIntent(
	ctx context.Context,
	amountSatang int64,
	checkoutID, idempotencyKey string,
) (*domain.PaymentIntent, error) {
	params := &stripe.PaymentIntentCreateParams{
		Amount:   stripe.Int64(amountSatang),
		Currency: stripe.String(string(stripe.CurrencyTHB)),
		AutomaticPaymentMethods: &stripe.PaymentIntentCreateAutomaticPaymentMethodsParams{
			Enabled: stripe.Bool(true),
		},
		Description: stripe.String("Ecommerce checkout " + checkoutID),
	}
	params.AddMetadata("checkout_id", checkoutID)
	params.SetIdempotencyKey(idempotencyKey)
	intent, err := g.createIntent(ctx, params)
	if err != nil {
		return nil, fmt.Errorf("create stripe payment intent: %w", err)
	}
	return &domain.PaymentIntent{
		Reference: intent.ID, ClientSecret: intent.ClientSecret, Status: string(intent.Status),
	}, nil
}

func (g *StripeGateway) CreateRefund(
	ctx context.Context,
	paymentReference string,
	amountSatang int64,
	refundRequestID, idempotencyKey string,
) (*domain.RefundResult, error) {
	params := &stripe.RefundCreateParams{
		Amount:        stripe.Int64(amountSatang),
		PaymentIntent: stripe.String(paymentReference),
		Reason:        stripe.String(string(stripe.RefundReasonRequestedByCustomer)),
	}
	params.AddMetadata("refund_request_id", refundRequestID)
	params.SetIdempotencyKey(idempotencyKey)
	result, err := g.createRefund(ctx, params)
	if err != nil {
		return nil, fmt.Errorf("create stripe refund: %w", err)
	}
	return refundResult(result), nil
}

func (g *StripeGateway) ParseWebhook(
	payload []byte,
	signature string,
) (*domain.ProviderWebhookEvent, error) {
	event, err := webhook.ConstructEvent(payload, signature, g.webhookSecret)
	if err != nil {
		return nil, fmt.Errorf("verify stripe webhook: %w", err)
	}
	switch event.Type {
	case stripe.EventTypePaymentIntentSucceeded,
		stripe.EventTypePaymentIntentPaymentFailed,
		stripe.EventTypePaymentIntentCanceled:
		var intent stripe.PaymentIntent
		if err := json.Unmarshal(event.Data.Raw, &intent); err != nil {
			return nil, fmt.Errorf("decode stripe payment intent: %w", err)
		}
		status := ""
		switch event.Type {
		case stripe.EventTypePaymentIntentSucceeded:
			status = "paid"
		case stripe.EventTypePaymentIntentPaymentFailed, stripe.EventTypePaymentIntentCanceled:
			status = "failed"
		}
		return &domain.ProviderWebhookEvent{
			ID: event.ID, Kind: domain.ProviderWebhookKindPayment,
			Payment: &domain.PaymentEvent{
				Reference: intent.ID, Status: status,
				AmountSatang: intent.Amount, Currency: string(intent.Currency),
			},
		}, nil
	case stripe.EventTypeRefundCreated,
		stripe.EventTypeRefundUpdated,
		stripe.EventTypeRefundFailed:
		var refund stripe.Refund
		if err := json.Unmarshal(event.Data.Raw, &refund); err != nil {
			return nil, fmt.Errorf("decode stripe refund: %w", err)
		}
		paymentReference := ""
		if refund.PaymentIntent != nil {
			paymentReference = refund.PaymentIntent.ID
		}
		return &domain.ProviderWebhookEvent{
			ID: event.ID, Kind: domain.ProviderWebhookKindRefund,
			Refund: &domain.RefundEvent{
				RefundRequestID:  refund.Metadata["refund_request_id"],
				Reference:        refund.ID,
				PaymentReference: paymentReference,
				Status:           string(refund.Status),
				AmountSatang:     refund.Amount,
				Currency:         string(refund.Currency),
				FailureReason:    string(refund.FailureReason),
			},
		}, nil
	default:
		return &domain.ProviderWebhookEvent{ID: event.ID}, nil
	}
}

func refundResult(refund *stripe.Refund) *domain.RefundResult {
	paymentReference := ""
	if refund.PaymentIntent != nil {
		paymentReference = refund.PaymentIntent.ID
	}
	return &domain.RefundResult{
		Reference: refund.ID, PaymentReference: paymentReference, Status: string(refund.Status),
		AmountSatang: refund.Amount, Currency: string(refund.Currency),
		FailureReason: string(refund.FailureReason),
	}
}

type MockGateway struct {
	refunds sync.Map
}

func NewMockGateway() *MockGateway          { return &MockGateway{} }
func (*MockGateway) Provider() string       { return "mock" }
func (*MockGateway) PublishableKey() string { return "" }
func (*MockGateway) IsMock() bool           { return true }
func (*MockGateway) ParseWebhook([]byte, string) (*domain.ProviderWebhookEvent, error) {
	return nil, errors.New("mock payment provider does not accept webhooks")
}

func (*MockGateway) CreateIntent(
	_ context.Context,
	_ int64,
	checkoutID, _ string,
) (*domain.PaymentIntent, error) {
	reference := "mock_pi_" + checkoutID
	return &domain.PaymentIntent{
		Reference: reference, ClientSecret: "mock_secret_" + checkoutID, Status: "requires_confirmation",
	}, nil
}

func (g *MockGateway) CreateRefund(
	_ context.Context,
	paymentReference string,
	amountSatang int64,
	refundRequestID, _ string,
) (*domain.RefundResult, error) {
	result := &domain.RefundResult{
		Reference:        "mock_re_" + refundRequestID,
		PaymentReference: paymentReference,
		Status:           "pending",
		AmountSatang:     amountSatang,
		Currency:         "thb",
	}
	g.refunds.Store(result.Reference, *result)
	return result, nil
}

func (g *MockGateway) GetRefund(
	_ context.Context,
	providerRefundID string,
) (*domain.RefundResult, error) {
	value, ok := g.refunds.Load(providerRefundID)
	if !ok {
		return nil, fmt.Errorf("mock refund %q not found", providerRefundID)
	}
	result := value.(domain.RefundResult)
	result.Status = model.RefundProviderStatusSucceeded
	return &result, nil
}
