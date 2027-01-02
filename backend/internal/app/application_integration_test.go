//go:build integration

package app_test

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"maps"
	"net/http"
	"net/http/httptest"
	"os"
	"regexp"
	"strings"
	"sync"
	"testing"
	"time"

	adaptermiddleware "ecommerce/backend/internal/adapter/http/middleware"
	"ecommerce/backend/internal/adapter/mongodb/db"
	"ecommerce/backend/internal/adapter/mongodb/repository"
	"ecommerce/backend/internal/app"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
	"github.com/gin-gonic/gin"
	"github.com/stripe/stripe-go/v85"
	stripewebhook "github.com/stripe/stripe-go/v85/webhook"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

const (
	testCustomerEmail = "test@example.com"
	testSellerEmail   = "seller@example.com"
	testAdminEmail    = "admin@example.com"
	testPassword      = "abc12345"
)

type integrationServer struct {
	// language is sent as Accept-Language when set.
	language string
	url      string
	client   *http.Client
	database *mongo.Database
	workers  []func(context.Context)
	emails   *emailRecorder
	mediaDir string
}

type apiEnvelope struct {
	Data      json.RawMessage `json:"data"`
	Message   string          `json:"message"`
	Error     json.RawMessage `json:"error"`
	Code      string          `json:"code"`
	RequestID string          `json:"request_id"`
	TraceID   string          `json:"trace_id"`
}

type apiResponse struct {
	status int
	body   []byte
	header http.Header
	apiEnvelope
}

type sessionData struct {
	Token        string     `json:"token"`
	RefreshToken string     `json:"refresh_token"`
	User         model.User `json:"user"`
}

type checkoutData struct {
	CheckoutID    string      `json:"checkout_id"`
	OrderIDs      []string    `json:"order_ids"`
	OrdersCreated int         `json:"orders_created"`
	Cart          *model.Cart `json:"cart"`
	Payment       struct {
		Provider     string `json:"provider"`
		ClientSecret string `json:"client_secret"`
		Reference    string `json:"reference"`
		Status       string `json:"status"`
		IsMock       bool   `json:"is_mock"`
	} `json:"payment"`
}

func TestDatabaseScaleReadinessMigrationContract(t *testing.T) {
	server := newIntegrationServer(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()

	wantIndexes := map[string][]string{
		"checkout_requests":      {"checkout_customer_order"},
		"inventory_movements":    {"inventory_movement_seller_created", "inventory_movement_reservation_type"},
		"products":               {"seller_products_updated", "product_catalog_newest", "product_catalog_category"},
		"notifications":          {"notification_recipient_created"},
		"orders":                 {"admin_orders_created", "seller_paid_orders_created", "customer_delivered_product", "customer_delivered_at", "sales_orders_paid_created", "sales_orders_cancelled_updated"},
		"seller_profiles":        {"seller_profiles_status_created", "seller_profiles_status_name"},
		"support_tickets":        {"support_updated"},
		"refund_requests":        {"refund_created", "refund_provider_reference", "refund_status_updated", "refund_reconciliation_claim_v2", "refund_status_completed"},
		"seller_ledger":          {"seller_ledger_kind_created"},
		"reviews":                {"review_product_helpful"},
		"review_votes":           {"review_vote_once", "review_vote_user_product"},
		"stock_alerts":           {"stock_alert_seller_product"},
		"content_reports":        {"content_report_target_reporter", "content_report_status_created", "content_report_reporter"},
		"stock_reservations":     {"stock_reservation_checkout_line", "stock_reservation_expiry", "stock_reservation_checkout_status", "stock_reservation_purge"},
		"payment_webhook_events": {"payment_webhook_event_purge", "payment_webhook_reference_received", "provider_event_kind_reference"},
	}
	for collection, names := range wantIndexes {
		specifications, err := server.database.Collection(collection).
			Indexes().ListSpecifications(ctx)
		if err != nil {
			t.Fatalf("list %s indexes: %v", collection, err)
		}
		actual := make(map[string]bool, len(specifications))
		for _, specification := range specifications {
			actual[specification.Name] = true
		}
		for _, name := range names {
			if !actual[name] {
				t.Errorf("%s is missing index %q", collection, name)
			}
		}
	}

	for _, collection := range []string{
		"users", "products", "orders", "support_tickets", "refund_requests",
	} {
		specifications, err := server.database.ListCollectionSpecifications(
			ctx,
			bson.M{"name": collection},
		)
		if err != nil {
			t.Fatalf("list %s collection options: %v", collection, err)
		}
		if len(specifications) != 1 {
			t.Fatalf("expected one %s collection specification, got %d", collection, len(specifications))
		}
		options := specifications[0].Options
		if got := options.Lookup("validationLevel"); got.Type != bson.TypeString || got.StringValue() != "moderate" {
			t.Errorf("%s validationLevel = %v, want moderate", collection, got)
		}
		if got := options.Lookup("validationAction"); got.Type != bson.TypeString || got.StringValue() != "warn" {
			t.Errorf("%s validationAction = %v, want warn", collection, got)
		}
		if got := options.Lookup("validator"); got.Type != bson.TypeEmbeddedDocument {
			t.Errorf("%s validator is missing: %v", collection, got)
		}
	}

	for _, collection := range []string{
		"stock_reservations", "payment_webhook_events", "inventory_movements",
	} {
		specifications, err := server.database.ListCollectionSpecifications(
			ctx,
			bson.M{"name": collection},
		)
		if err != nil {
			t.Fatalf("list %s collection options: %v", collection, err)
		}
		if len(specifications) != 1 {
			t.Fatalf("expected one %s collection specification, got %d", collection, len(specifications))
		}
		options := specifications[0].Options
		if got := options.Lookup("validationLevel"); got.Type != bson.TypeString || got.StringValue() != "strict" {
			t.Errorf("%s validationLevel = %v, want strict", collection, got)
		}
		if got := options.Lookup("validationAction"); got.Type != bson.TypeString || got.StringValue() != "error" {
			t.Errorf("%s validationAction = %v, want error", collection, got)
		}
		if got := options.Lookup("validator"); got.Type != bson.TypeEmbeddedDocument {
			t.Errorf("%s validator is missing: %v", collection, got)
		}
	}
}

func TestCriticalInventoryQueryPlansUseExpectedIndexes(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Explain Plan Product", 199))
	customerUser := registerCustomer(t, server, "explain.customer@example.com")
	customer := login(t, server, customerUser.Email, testPassword)
	added := server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 1,
	})
	requireSuccess(t, added, http.StatusOK)
	checkoutResponse := server.request(
		t,
		http.MethodPost,
		"/api/v1/cart/checkout",
		customer.Token,
		"explain-checkout-0001",
		map[string]any{},
	)
	requireSuccess(t, checkoutResponse, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, checkoutResponse.Data, &checkout)
	orderID, err := model.IDFromHex(checkout.OrderIDs[0])
	if err != nil {
		t.Fatalf("parse explain order id: %v", err)
	}

	tests := []struct {
		name       string
		collection string
		filter     bson.M
		sort       bson.D
		index      string
	}{
		{
			name:       "expired reservation sweep",
			collection: "stock_reservations",
			filter: bson.M{
				"status":     model.StockReservationReserved,
				"expires_at": bson.M{"$lte": time.Now().UTC().Add(time.Hour)},
			},
			sort:  bson.D{{Key: "expires_at", Value: 1}},
			index: "stock_reservation_expiry",
		},
		{
			name:       "seller inventory ledger",
			collection: "inventory_movements",
			filter:     bson.M{"seller_id": seller.User.ID},
			sort: bson.D{
				{Key: "created_at", Value: -1},
				{Key: "_id", Value: -1},
			},
			index: "inventory_movement_seller_created",
		},
		{
			name:       "customer checkout status",
			collection: "checkout_requests",
			filter: bson.M{
				"user_id":   customer.User.ID,
				"order_ids": orderID,
			},
			index: "checkout_customer_order",
		},
		{
			name:       "stuck provider refund recovery",
			collection: "refund_requests",
			filter: bson.M{
				"status":                model.RefundStatusApprovedPendingProvider,
				"provider_refund_id":    bson.M{"$type": "string", "$ne": ""},
				"next_reconcile_at":     bson.M{"$lte": time.Now().UTC()},
				"reconcile_lease_until": bson.M{"$lte": time.Now().UTC()},
			},
			sort: bson.D{
				{Key: "next_reconcile_at", Value: 1},
				{Key: "_id", Value: 1},
			},
			index: "refund_reconciliation_claim_v2",
		},
		{
			name:       "refund provider event history",
			collection: "payment_webhook_events",
			filter: bson.M{
				"kind":      domain.ProviderWebhookKindRefund,
				"reference": "re_test_42",
			},
			sort:  bson.D{{Key: "received_at", Value: -1}},
			index: "provider_event_kind_reference",
		},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			assertFindExplainUsesIndex(
				t,
				server.database,
				test.collection,
				test.filter,
				test.sort,
				test.index,
			)
		})
	}
}

func TestRefundReconciliationClaimPlanIsUnhintedAndSortFree(t *testing.T) {
	server := newIntegrationServer(t)
	now := time.Now().UTC()
	documents := make([]any, 0, 5_025)
	for i := 0; i < 5_000; i++ {
		documents = append(documents, model.RefundRequest{
			ID: model.NewID(), OrderID: model.NewID(), CustomerID: model.NewID(),
			Reason: "terminal refund fixture", Status: model.RefundStatusCompleted,
			AmountSatang: 19_900, Currency: "thb", PaymentProvider: "stripe",
			PaymentReference: fmt.Sprintf("pi_terminal_%d", i),
			CreatedAt:        now, UpdatedAt: now,
		})
	}
	dueAt := now.Add(-time.Minute)
	for i := 0; i < 25; i++ {
		documents = append(documents, model.RefundRequest{
			ID: model.NewID(), OrderID: model.NewID(), CustomerID: model.NewID(),
			Reason: "due refund fixture", Status: model.RefundStatusApprovedPendingProvider,
			AmountSatang: 19_900, Currency: "thb", PaymentProvider: "stripe",
			PaymentReference: fmt.Sprintf("pi_due_%d", i),
			ProviderRefundID: fmt.Sprintf("re_due_%d", i),
			ProviderStatus:   model.RefundProviderStatusPending,
			NextReconcileAt:  &dueAt, CreatedAt: now, UpdatedAt: now,
		})
	}
	if _, err := server.database.Collection("refund_requests").InsertMany(
		t.Context(),
		documents,
	); err != nil {
		t.Fatalf("insert refund claim plan fixtures: %v", err)
	}

	filter := bson.M{
		"status":             model.RefundStatusApprovedPendingProvider,
		"provider_refund_id": bson.M{"$type": "string", "$ne": ""},
		"$and": bson.A{
			bson.M{"$or": bson.A{
				bson.M{"next_reconcile_at": bson.M{"$exists": false}},
				bson.M{"next_reconcile_at": bson.M{"$lte": now}},
			}},
			bson.M{"$or": bson.A{
				bson.M{"reconcile_lease_until": bson.M{"$exists": false}},
				bson.M{"reconcile_lease_until": bson.M{"$lte": now}},
			}},
		},
	}
	find := bson.D{
		{Key: "find", Value: "refund_requests"},
		{Key: "filter", Value: filter},
		{Key: "sort", Value: bson.D{
			{Key: "next_reconcile_at", Value: 1},
			{Key: "_id", Value: 1},
		}},
		{Key: "limit", Value: int64(20)},
	}
	var result struct {
		QueryPlanner struct {
			WinningPlan bson.M `bson:"winningPlan"`
		} `bson:"queryPlanner"`
		ExecutionStats struct {
			Returned     int64 `bson:"nReturned"`
			KeysExamined int64 `bson:"totalKeysExamined"`
			DocsExamined int64 `bson:"totalDocsExamined"`
		} `bson:"executionStats"`
	}
	if err := server.database.RunCommand(t.Context(), bson.D{
		{Key: "explain", Value: find},
		{Key: "verbosity", Value: "executionStats"},
	}).Decode(&result); err != nil {
		t.Fatalf("explain unhinted refund claim: %v", err)
	}
	plan, err := bson.MarshalExtJSON(result.QueryPlanner.WinningPlan, false, false)
	if err != nil {
		t.Fatalf("marshal unhinted refund claim plan: %v", err)
	}
	planText := string(plan)
	if !strings.Contains(planText, `"indexName":"refund_reconciliation_claim_v2"`) {
		t.Fatalf("optimizer did not select refund_reconciliation_claim_v2: %s", planText)
	}
	if strings.Contains(planText, `"stage":"COLLSCAN"`) ||
		strings.Contains(planText, `"stage":"SORT"`) {
		t.Fatalf("refund claim plan contains a scan or blocking sort: %s", planText)
	}
	if result.ExecutionStats.Returned != 20 ||
		result.ExecutionStats.KeysExamined != 20 ||
		result.ExecutionStats.DocsExamined != 20 {
		t.Fatalf(
			"refund claim plan returned=%d keys=%d docs=%d, want 20/20/20",
			result.ExecutionStats.Returned,
			result.ExecutionStats.KeysExamined,
			result.ExecutionStats.DocsExamined,
		)
	}
	t.Logf(
		"unhinted refund claim uses refund_reconciliation_claim_v2: returned=%d keys_examined=%d docs_examined=%d",
		result.ExecutionStats.Returned,
		result.ExecutionStats.KeysExamined,
		result.ExecutionStats.DocsExamined,
	)
}

func TestRefundReconciliationClaimIsAtomicAcrossWorkers(t *testing.T) {
	server := newIntegrationServer(t)
	refunds := repository.NewRefundRepository(server.database)
	now := time.Now().UTC()
	dueAt := now.Add(-time.Minute)
	request := &model.RefundRequest{
		OrderID: model.NewID(), CustomerID: model.NewID(),
		Reason:       "atomic refund claim fixture",
		Status:       model.RefundStatusApprovedPendingProvider,
		AmountSatang: 19_900, Currency: "thb", PaymentProvider: "stripe",
		PaymentReference: "pi_atomic_claim", ProviderRefundID: "re_atomic_claim",
		ProviderStatus:  model.RefundProviderStatusPending,
		NextReconcileAt: &dueAt,
	}
	if err := refunds.Create(t.Context(), request); err != nil {
		t.Fatalf("create atomic refund claim fixture: %v", err)
	}

	const workerCount = 32
	claims := make(chan *model.RefundRequest, workerCount)
	errors := make(chan error, workerCount)
	var group sync.WaitGroup
	for i := 0; i < workerCount; i++ {
		group.Add(1)
		go func(worker int) {
			defer group.Done()
			claimed, err := refunds.ClaimProviderReconciliation(
				t.Context(),
				fmt.Sprintf("worker-%02d", worker),
				now,
				time.Minute,
			)
			if err != nil {
				errors <- err
				return
			}
			if claimed != nil {
				claims <- claimed
			}
		}(i)
	}
	group.Wait()
	close(claims)
	close(errors)
	for err := range errors {
		t.Errorf("claim refund reconciliation: %v", err)
	}
	claimCount := 0
	for range claims {
		claimCount++
	}
	if claimCount != 1 {
		t.Fatalf("atomic claim winners = %d, want 1", claimCount)
	}
	stored, err := refunds.FindByID(t.Context(), request.ID)
	if err != nil {
		t.Fatalf("reload claimed refund: %v", err)
	}
	if stored == nil || stored.ReconcileAttempts != 1 ||
		stored.ReconcileWorkerID == "" || stored.ReconcileLeaseUntil == nil ||
		!stored.ReconcileLeaseUntil.After(now) {
		t.Fatalf("unexpected atomic claim state: %+v", stored)
	}
}

func TestStripeTestModeCheckoutAndRefundE2E(t *testing.T) {
	secretKey := strings.TrimSpace(os.Getenv("STRIPE_TEST_SECRET_KEY"))
	if secretKey == "" {
		t.Skip("STRIPE_TEST_SECRET_KEY is not set")
	}
	if !strings.HasPrefix(secretKey, "sk_test_") {
		t.Fatal("STRIPE_TEST_SECRET_KEY must be a Stripe test-mode key")
	}
	const webhookSecret = "whsec_local_integration_contract"
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.PaymentProvider = "stripe"
		cfg.StripeSecretKey = secretKey
		cfg.StripePublishableKey = "pk_test_integration"
		cfg.StripeWebhookSecret = webhookSecret
	})

	seller := login(t, server, testSellerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Stripe E2E Product", 100))
	customerUser := registerCustomer(t, server, "stripe.e2e.customer@example.com")
	customer := login(t, server, customerUser.Email, testPassword)
	requireSuccess(t, server.request(
		t, http.MethodPost, "/api/v1/cart/add", customer.Token, "",
		map[string]any{"product_id": product.ID.Hex(), "quantity": 1},
	), http.StatusOK)
	checkoutResponse := server.request(
		t, http.MethodPost, "/api/v1/cart/checkout", customer.Token,
		"stripe-integration-checkout-0001", map[string]any{},
	)
	requireSuccess(t, checkoutResponse, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, checkoutResponse.Data, &checkout)
	if checkout.Payment.Provider != "stripe" || checkout.Payment.IsMock ||
		checkout.Payment.Reference == "" || len(checkout.OrderIDs) != 1 {
		t.Fatalf("unexpected Stripe checkout session: %+v", checkout)
	}

	client := stripe.NewClient(secretKey)
	confirmed, err := client.V1PaymentIntents.Confirm(
		t.Context(), checkout.Payment.Reference,
		&stripe.PaymentIntentConfirmParams{
			PaymentMethod: stripe.String("pm_card_visa"),
			ReturnURL:     stripe.String("https://example.com/payments/return"),
		},
	)
	if err != nil {
		t.Fatalf("confirm Stripe test-mode checkout: %v", err)
	}
	paymentPayload, paymentSignature := signedStripeEvent(t, webhookSecret, map[string]any{
		"id": "evt_local_payment_" + checkout.CheckoutID, "object": "event",
		"type": "payment_intent.succeeded", "api_version": stripe.APIVersion,
		"data": map[string]any{"object": map[string]any{
			"id": confirmed.ID, "object": "payment_intent", "amount": confirmed.Amount,
			"currency": string(confirmed.Currency), "status": "succeeded",
		}},
	})
	if status := server.postStripeWebhook(t, paymentPayload, paymentSignature); status != http.StatusOK {
		t.Fatalf("payment webhook status = %d, want 200", status)
	}

	orderPath := "/api/v1/seller/orders/" + checkout.OrderIDs[0] + "/fulfillment"
	for _, body := range []map[string]any{
		{"status": model.OrderStatusProcessing},
		{"status": model.OrderStatusShipped, "tracking_carrier": "Integration Express", "tracking_number": "TRACK-42"},
		{"status": model.OrderStatusDelivered},
	} {
		requireSuccess(t, server.request(t, http.MethodPut, orderPath, seller.Token, "", body), http.StatusOK)
	}
	refundResponse := server.request(
		t, http.MethodPost, "/api/v1/orders/"+checkout.OrderIDs[0]+"/refund-requests",
		customer.Token, "", map[string]any{
			"reason": "The delivered integration item arrived damaged and unusable.",
		},
	)
	requireSuccess(t, refundResponse, http.StatusCreated)
	var refundRequest model.RefundRequest
	decodeJSON(t, refundResponse.Data, &refundRequest)
	admin := login(t, server, testAdminEmail, testPassword)
	requireSuccess(t, server.request(
		t, http.MethodPut, "/api/v1/admin/refund-requests/"+refundRequest.ID.Hex(),
		admin.Token, "", map[string]any{
			"status": model.RefundStatusApprovedPendingProvider, "resolution": "Approved by integration test",
		},
	), http.StatusOK)
	if err := server.database.Collection("refund_requests").FindOne(
		t.Context(), bson.M{"_id": refundRequest.ID},
	).Decode(&refundRequest); err != nil {
		t.Fatalf("reload provider refund request: %v", err)
	}
	if refundRequest.ProviderRefundID == "" {
		t.Fatalf("provider refund identity was not stored: %+v", refundRequest)
	}
	refundPayload, refundSignature := signedStripeEvent(t, webhookSecret, map[string]any{
		"id": "evt_local_refund_" + refundRequest.ID.Hex(), "object": "event",
		"type": "refund.updated", "api_version": stripe.APIVersion,
		"data": map[string]any{"object": map[string]any{
			"id": refundRequest.ProviderRefundID, "object": "refund",
			"amount": refundRequest.AmountSatang, "currency": refundRequest.Currency,
			"payment_intent": refundRequest.PaymentReference, "status": "succeeded",
			"metadata": map[string]string{"refund_request_id": refundRequest.ID.Hex()},
		}},
	})
	if status := server.postStripeWebhook(t, refundPayload, refundSignature); status != http.StatusOK {
		t.Fatalf("refund webhook status = %d, want 200", status)
	}
	var order model.Order
	orderID, err := model.IDFromHex(checkout.OrderIDs[0])
	if err != nil {
		t.Fatalf("parse Stripe order ID: %v", err)
	}
	if err := server.database.Collection("orders").FindOne(
		t.Context(), bson.M{"_id": orderID},
	).Decode(&order); err != nil {
		t.Fatalf("reload refunded order: %v", err)
	}
	if err := server.database.Collection("refund_requests").FindOne(
		t.Context(), bson.M{"_id": refundRequest.ID},
	).Decode(&refundRequest); err != nil {
		t.Fatalf("reload completed refund: %v", err)
	}
	if order.Status != model.OrderStatusRefunded || order.PaymentStatus != model.PaymentStatusRefunded ||
		refundRequest.Status != model.RefundStatusCompleted || refundRequest.CompletedAt == nil {
		t.Fatalf("Stripe refund was not fully reconciled: order=%+v refund=%+v", order, refundRequest)
	}
}

func TestAuthenticationAndAuthorizationContract(t *testing.T) {
	server := newIntegrationServer(t)

	invalid := server.request(t, http.MethodPost, "/api/v1/auth/register", "", "", map[string]any{})
	requireError(t, invalid, http.StatusBadRequest, "validation_error")
	var fields map[string]string
	decodeJSON(t, invalid.Error, &fields)
	for _, field := range []string{
		"name", "lastname", "age", "gender", "email", "address", "password", "confirm_password", "accept_privacy_policy",
	} {
		if fields[field] == "" {
			t.Fatalf("validation error missing %q: %s", field, invalid.body)
		}
	}

	registration := map[string]any{
		"name": "Contract", "lastname": "Customer", "age": 28,
		"gender": "Other", "email": "contract.customer@example.com",
		"address": "Bangkok", "password": testPassword,
		"confirm_password":      testPassword,
		"accept_privacy_policy": true, "privacy_policy_version": model.PrivacyPolicyVersion,
	}
	created := server.request(t, http.MethodPost, "/api/v1/auth/register", "", "", registration)
	requireSuccess(t, created, http.StatusCreated)
	var registered model.User
	decodeJSON(t, created.Data, &registered)
	if registered.ID.IsZero() || registered.Email != "contract.customer@example.com" {
		t.Fatalf("unexpected registered user: %+v", registered)
	}
	if len(registered.Role) != 1 || registered.Role[0] != "customer" {
		t.Fatalf("unexpected registration role: %v", registered.Role)
	}
	assertSensitiveFieldsAbsent(t, created.Data)

	duplicate := server.request(t, http.MethodPost, "/api/v1/auth/register", "", "", registration)
	requireError(t, duplicate, http.StatusConflict, "conflict")

	session := login(t, server, "contract.customer@example.com", testPassword)
	if session.Token == "" || session.RefreshToken == "" {
		t.Fatal("login response did not include both access and refresh tokens")
	}
	me := server.request(t, http.MethodGet, "/api/v1/users/me", session.Token, "", nil)
	requireSuccess(t, me, http.StatusOK)
	assertSensitiveFieldsAbsent(t, me.Data)

	refreshed := server.request(t, http.MethodPost, "/api/v1/auth/refresh", "", "", map[string]any{
		"refresh_token": session.RefreshToken,
	})
	requireSuccess(t, refreshed, http.StatusOK)
	var rotated sessionData
	decodeJSON(t, refreshed.Data, &rotated)
	if rotated.RefreshToken == "" || rotated.RefreshToken == session.RefreshToken {
		t.Fatal("refresh token was not rotated")
	}

	logout := server.request(t, http.MethodPost, "/api/v1/auth/logout", "", "", map[string]any{
		"refresh_token": rotated.RefreshToken,
	})
	requireSuccess(t, logout, http.StatusOK)
	revoked := server.request(t, http.MethodPost, "/api/v1/auth/refresh", "", "", map[string]any{
		"refresh_token": rotated.RefreshToken,
	})
	requireError(t, revoked, http.StatusUnauthorized, "unauthorized")

	missingToken := server.request(t, http.MethodGet, "/api/v1/users/me", "", "", nil)
	requireError(t, missingToken, http.StatusUnauthorized, "unauthorized")
	adminDenied := server.request(t, http.MethodGet, "/api/v1/admin/stats", session.Token, "", nil)
	requireError(t, adminDenied, http.StatusForbidden, "forbidden")
	sellerDenied := server.request(t, http.MethodPost, "/api/v1/products", session.Token, "", validProduct("Denied", 10))
	requireError(t, sellerDenied, http.StatusForbidden, "forbidden")

	admin := login(t, server, testAdminEmail, testPassword)
	ban := server.request(
		t,
		http.MethodPut,
		"/api/v1/admin/users/"+registered.ID.Hex()+"/ban",
		admin.Token,
		"",
		map[string]any{"banned": true},
	)
	requireSuccess(t, ban, http.StatusOK)
	activeTokenDenied := server.request(t, http.MethodGet, "/api/v1/users/me", session.Token, "", nil)
	requireError(t, activeTokenDenied, http.StatusForbidden, "forbidden")
	bannedLogin := server.request(t, http.MethodPost, "/api/v1/auth/login", "", "", map[string]any{
		"email": "contract.customer@example.com", "password": testPassword,
	})
	requireError(t, bannedLogin, http.StatusForbidden, "forbidden")
}

func TestChangePasswordEndsOtherSessions(t *testing.T) {
	server := newIntegrationServer(t)
	const email = "rotation.customer@example.com"
	const newPassword = "N3w-Password!"
	registered := server.request(t, http.MethodPost, "/api/v1/auth/register", "", "", map[string]any{
		"name": "Rotation", "lastname": "Customer", "age": 30,
		"gender": "Other", "email": email, "address": "Bangkok",
		"password": testPassword, "confirm_password": testPassword,
		"accept_privacy_policy": true, "privacy_policy_version": model.PrivacyPolicyVersion,
	})
	requireSuccess(t, registered, http.StatusCreated)
	otherDevice := login(t, server, email, testPassword)
	thisDevice := login(t, server, email, testPassword)
	// JWT issue times have one-second precision; wait so the existing access
	// tokens are unambiguously older than the password change.
	time.Sleep(1100 * time.Millisecond)

	wrongCurrent := server.request(t, http.MethodPut, "/api/v1/users/me/password", thisDevice.Token, "", map[string]any{
		"current_password": "wrong-pass1", "new_password": newPassword,
	})
	requireError(t, wrongCurrent, http.StatusBadRequest, "validation_error")
	weak := server.request(t, http.MethodPut, "/api/v1/users/me/password", thisDevice.Token, "", map[string]any{
		"current_password": testPassword, "new_password": "onlyletters",
	})
	requireError(t, weak, http.StatusBadRequest, "validation_error")

	changed := server.request(t, http.MethodPut, "/api/v1/users/me/password", thisDevice.Token, "", map[string]any{
		"current_password": testPassword, "new_password": newPassword,
	})
	requireSuccess(t, changed, http.StatusOK)
	assertSensitiveFieldsAbsent(t, changed.Data)
	var renewed sessionData
	decodeJSON(t, changed.Data, &renewed)
	if renewed.Token == "" || renewed.RefreshToken == "" {
		t.Fatalf("password change did not return a token pair: %s", changed.body)
	}

	oldAccess := server.request(t, http.MethodGet, "/api/v1/users/me", otherDevice.Token, "", nil)
	requireError(t, oldAccess, http.StatusUnauthorized, "unauthorized")
	oldRefresh := server.request(t, http.MethodPost, "/api/v1/auth/refresh", "", "", map[string]any{
		"refresh_token": otherDevice.RefreshToken,
	})
	requireError(t, oldRefresh, http.StatusUnauthorized, "unauthorized")

	// The old refresh attempt above must not sign out the device that changed
	// the password through refresh-token reuse detection.
	stillSignedIn := server.request(t, http.MethodPost, "/api/v1/auth/refresh", "", "", map[string]any{
		"refresh_token": renewed.RefreshToken,
	})
	requireSuccess(t, stillSignedIn, http.StatusOK)
	me := server.request(t, http.MethodGet, "/api/v1/users/me", renewed.Token, "", nil)
	requireSuccess(t, me, http.StatusOK)

	oldLogin := server.request(t, http.MethodPost, "/api/v1/auth/login", "", "", map[string]any{
		"email": email, "password": testPassword,
	})
	requireError(t, oldLogin, http.StatusUnauthorized, "unauthorized")
	_ = login(t, server, email, newPassword)
}

func TestProductCartCheckoutAndOrderWorkflow(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)

	first := createProduct(t, server, seller.Token, validProduct("Integration Keyboard", 99.50))
	secondDraft := validProduct("Integration Mouse", 49.25)
	secondDraft["stock"] = 5
	second := createProduct(t, server, seller.Token, secondDraft)
	if first.PriceSatang != 9950 || second.PriceSatang != 4925 {
		t.Fatalf("prices were not canonicalized to satang: %d, %d", first.PriceSatang, second.PriceSatang)
	}

	pageResponse := server.request(
		t,
		http.MethodGet,
		"/api/v1/products?page=1&limit=1&sort=price_asc",
		"",
		"",
		nil,
	)
	requireSuccess(t, pageResponse, http.StatusOK)
	var page model.ProductPage
	decodeJSON(t, pageResponse.Data, &page)
	if len(page.Items) != 1 || page.Items[0].ID != second.ID {
		t.Fatalf("price pagination returned unexpected items: %+v", page.Items)
	}
	if page.Meta.Page != 1 || page.Meta.Limit != 1 || page.Meta.Total != 2 ||
		page.Meta.TotalPages != 2 || !page.Meta.HasNext || page.Meta.HasPrevious {
		t.Fatalf("unexpected pagination metadata: %+v", page.Meta)
	}

	invalidRange := server.request(
		t,
		http.MethodGet,
		"/api/v1/products?min_price=100&max_price=10",
		"",
		"",
		nil,
	)
	requireError(t, invalidRange, http.StatusBadRequest, "validation_error")

	invalidCart := server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": first.ID.Hex(), "quantity": 0,
	})
	requireError(t, invalidCart, http.StatusBadRequest, "validation_error")
	added := server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": first.ID.Hex(), "quantity": 2,
	})
	requireSuccess(t, added, http.StatusOK)
	var cart model.Cart
	decodeJSON(t, added.Data, &cart)
	if len(cart.Items) != 1 || cart.Items[0].Quantity != 2 || cart.Items[0].PriceSatang != 9950 {
		t.Fatalf("unexpected cart after add: %+v", cart)
	}
	updated := server.request(t, http.MethodPut, "/api/v1/cart/update", customer.Token, "", map[string]any{
		"product_id": first.ID.Hex(), "quantity": 3,
	})
	requireSuccess(t, updated, http.StatusOK)
	decodeJSON(t, updated.Data, &cart)
	if len(cart.Items) != 1 || cart.Items[0].Quantity != 3 {
		t.Fatalf("unexpected cart after update: %+v", cart)
	}

	missingKey := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, "", map[string]any{})
	requireError(t, missingKey, http.StatusBadRequest, "validation_error")
	const checkoutKey = "integration-checkout-order-0001"
	checkoutResponse := server.request(
		t,
		http.MethodPost,
		"/api/v1/cart/checkout",
		customer.Token,
		checkoutKey,
		map[string]any{},
	)
	requireSuccess(t, checkoutResponse, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, checkoutResponse.Data, &checkout)
	if checkout.CheckoutID == "" || checkout.OrdersCreated != 1 || len(checkout.OrderIDs) != 1 {
		t.Fatalf("unexpected checkout identifiers: %+v", checkout)
	}
	if !checkout.Payment.IsMock || checkout.Payment.Provider != "mock" || checkout.Payment.Reference == "" {
		t.Fatalf("unexpected payment session: %+v", checkout.Payment)
	}
	if checkout.Cart == nil || len(checkout.Cart.Items) != 0 {
		t.Fatalf("checked-out items were not removed from cart: %+v", checkout.Cart)
	}
	pendingStatusResponse := server.request(
		t,
		http.MethodGet,
		"/api/v1/orders/"+checkout.OrderIDs[0]+"/checkout-status",
		customer.Token,
		"",
		nil,
	)
	requireSuccess(t, pendingStatusResponse, http.StatusOK)
	var pendingStatus model.CheckoutInventoryStatus
	decodeJSON(t, pendingStatusResponse.Data, &pendingStatus)
	if pendingStatus.PaymentStatus != model.PaymentStatusPending ||
		pendingStatus.ReservationStatus != model.StockReservationReserved ||
		len(pendingStatus.Reservations) != 1 {
		t.Fatalf("unexpected pending customer checkout status: %+v", pendingStatus)
	}
	checkoutID, err := model.IDFromHex(checkout.CheckoutID)
	if err != nil {
		t.Fatalf("parse checkout id: %v", err)
	}
	var reserved model.StockReservation
	if err := server.database.Collection("stock_reservations").FindOne(
		t.Context(),
		bson.M{"checkout_id": checkoutID},
	).Decode(&reserved); err != nil {
		t.Fatalf("find stock reservation: %v", err)
	}
	if reserved.Status != model.StockReservationReserved || reserved.Quantity != 3 || reserved.ExpiresAt.IsZero() {
		t.Fatalf("unexpected active stock reservation: %+v", reserved)
	}

	confirm := server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "", map[string]any{
		"reference": checkout.Payment.Reference,
	})
	requireSuccess(t, confirm, http.StatusOK)
	paidStatusResponse := server.request(
		t,
		http.MethodGet,
		"/api/v1/orders/"+checkout.OrderIDs[0]+"/checkout-status",
		customer.Token,
		"",
		nil,
	)
	requireSuccess(t, paidStatusResponse, http.StatusOK)
	var paidStatus model.CheckoutInventoryStatus
	decodeJSON(t, paidStatusResponse.Data, &paidStatus)
	if paidStatus.PaymentStatus != model.PaymentStatusPaid ||
		paidStatus.ReservationStatus != model.StockReservationCommitted {
		t.Fatalf("unexpected paid customer checkout status: %+v", paidStatus)
	}
	if err := server.database.Collection("stock_reservations").FindOne(
		t.Context(),
		bson.M{"checkout_id": checkoutID},
	).Decode(&reserved); err != nil {
		t.Fatalf("reload stock reservation: %v", err)
	}
	if reserved.Status != model.StockReservationCommitted || reserved.PurgeAt == nil {
		t.Fatalf("unexpected committed stock reservation: %+v", reserved)
	}

	ordersResponse := server.request(t, http.MethodGet, "/api/v1/orders", customer.Token, "", nil)
	requireSuccess(t, ordersResponse, http.StatusOK)
	var orders []model.Order
	decodeJSON(t, ordersResponse.Data, &orders)
	if len(orders) != 1 || orders[0].ID.Hex() != checkout.OrderIDs[0] {
		t.Fatalf("unexpected customer orders: %+v", orders)
	}
	if orders[0].Status != model.OrderStatusPaid || orders[0].PaymentStatus != model.PaymentStatusPaid ||
		orders[0].TotalSatang != 3*first.PriceSatang {
		t.Fatalf("unexpected paid order contract: %+v", orders[0])
	}
	assertSensitiveFieldsAbsent(t, ordersResponse.Data)

	detail := server.request(t, http.MethodGet, "/api/v1/orders/"+orders[0].ID.Hex(), customer.Token, "", nil)
	requireSuccess(t, detail, http.StatusOK)
	var orderDetail model.Order
	decodeJSON(t, detail.Data, &orderDetail)
	if orderDetail.ID != orders[0].ID || len(orderDetail.Items) != 1 {
		t.Fatalf("unexpected order detail: %+v", orderDetail)
	}

	otherRegistration := registerCustomer(t, server, "other.customer@example.com")
	other := login(t, server, otherRegistration.Email, testPassword)
	otherDenied := server.request(t, http.MethodGet, "/api/v1/orders/"+orders[0].ID.Hex(), other.Token, "", nil)
	requireError(t, otherDenied, http.StatusNotFound, "not_found")

	sellerOrders := server.request(t, http.MethodGet, "/api/v1/seller/orders", seller.Token, "", nil)
	requireSuccess(t, sellerOrders, http.StatusOK)
	var sellerOrderList []model.Order
	decodeJSON(t, sellerOrders.Data, &sellerOrderList)
	if len(sellerOrderList) != 1 || sellerOrderList[0].ID != orders[0].ID {
		t.Fatalf("unexpected seller orders: %+v", sellerOrderList)
	}
	movementResponse := server.request(
		t,
		http.MethodGet,
		"/api/v1/seller/inventory-movements",
		seller.Token,
		"",
		nil,
	)
	requireSuccess(t, movementResponse, http.StatusOK)
	var movementPage model.InventoryMovementPage
	decodeJSON(t, movementResponse.Data, &movementPage)
	if len(movementPage.Items) != 2 ||
		movementPage.Items[0].Type != model.InventoryMovementCommitted ||
		movementPage.Items[1].Type != model.InventoryMovementReserved {
		t.Fatalf("unexpected seller inventory ledger: %+v", movementPage)
	}
	customerSellerDenied := server.request(t, http.MethodGet, "/api/v1/seller/orders", customer.Token, "", nil)
	requireError(t, customerSellerDenied, http.StatusForbidden, "forbidden")
	fulfillment := server.request(
		t,
		http.MethodPut,
		"/api/v1/seller/orders/"+orders[0].ID.Hex()+"/fulfillment",
		seller.Token,
		"",
		map[string]any{"status": model.OrderStatusProcessing},
	)
	requireSuccess(t, fulfillment, http.StatusOK)

	replayed := server.request(
		t,
		http.MethodPost,
		"/api/v1/cart/checkout",
		customer.Token,
		checkoutKey,
		map[string]any{},
	)
	requireSuccess(t, replayed, http.StatusOK)
	var replayedCheckout checkoutData
	decodeJSON(t, replayed.Data, &replayedCheckout)
	if replayedCheckout.CheckoutID != checkout.CheckoutID ||
		len(replayedCheckout.OrderIDs) != 1 || replayedCheckout.OrderIDs[0] != checkout.OrderIDs[0] {
		t.Fatalf("idempotent checkout returned a different result: %+v", replayedCheckout)
	}

	productDetail := server.request(t, http.MethodGet, "/api/v1/products/"+first.ID.Hex(), "", "", nil)
	requireSuccess(t, productDetail, http.StatusOK)
	var stocked model.Product
	decodeJSON(t, productDetail.Data, &stocked)
	if stocked.Stock != 7 {
		t.Fatalf("stock reservation mismatch: got %d, want 7", stocked.Stock)
	}
}

func TestAdminWorkflowPaginationAndAuditContract(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	product, order := createPaidOrder(t, server, seller, customer, "Admin Contract Product")

	customerDenied := server.request(t, http.MethodGet, "/api/v1/admin/stats", customer.Token, "", nil)
	requireError(t, customerDenied, http.StatusForbidden, "forbidden")

	statsResponse := server.request(t, http.MethodGet, "/api/v1/admin/stats", admin.Token, "", nil)
	requireSuccess(t, statsResponse, http.StatusOK)
	var stats struct {
		TotalUsers    int     `json:"total_users"`
		TotalProducts int     `json:"total_products"`
		TotalOrders   int     `json:"total_orders"`
		TotalRevenue  float64 `json:"total_revenue"`
	}
	decodeJSON(t, statsResponse.Data, &stats)
	if stats.TotalUsers < 3 || stats.TotalProducts != 1 || stats.TotalOrders != 1 || stats.TotalRevenue <= 0 {
		t.Fatalf("unexpected admin stats: %+v", stats)
	}
	now := time.Now().UTC()
	checkoutID := model.NewID()
	reservation := model.StockReservation{
		ID: model.NewID(), CheckoutID: checkoutID, UserID: customer.User.ID,
		SellerID: seller.User.ID, ProductID: product.ID, ProductName: product.Name,
		Quantity: 1, Status: model.StockReservationReserved,
		ExpiresAt: now.Add(-10 * time.Minute), CreatedAt: now.Add(-25 * time.Minute),
		UpdatedAt: now.Add(-25 * time.Minute),
	}
	if _, err := server.database.Collection("stock_reservations").InsertOne(
		t.Context(), reservation,
	); err != nil {
		t.Fatalf("insert stuck reservation fixture: %v", err)
	}
	if _, err := server.database.Collection("checkout_requests").InsertOne(
		t.Context(),
		model.CheckoutRequest{
			ID: checkoutID, UserID: customer.User.ID, Key: "stuck-reservation-fixture",
			Fingerprint: "fixture", OrderIDs: []model.ID{model.NewID()}, OrderCount: 1,
			TotalSatang: 100, PaymentStatus: model.PaymentStatusPending,
			ExpiresAt: reservation.ExpiresAt, CreatedAt: reservation.CreatedAt,
			UpdatedAt: reservation.UpdatedAt,
		},
	); err != nil {
		t.Fatalf("insert stuck checkout fixture: %v", err)
	}
	issuesResponse := server.request(
		t,
		http.MethodGet,
		"/api/v1/admin/operations/reservations",
		admin.Token,
		"",
		nil,
	)
	requireSuccess(t, issuesResponse, http.StatusOK)
	var issues model.AdminStockReservationPage
	decodeJSON(t, issuesResponse.Data, &issues)
	if len(issues.Items) != 1 || issues.Items[0].Issue != "stuck" ||
		issues.Items[0].PaymentStatus != model.PaymentStatusPending {
		t.Fatalf("unexpected admin reservation issues: %+v", issues)
	}

	usersResponse := server.request(t, http.MethodGet, "/api/v1/admin/users", admin.Token, "", nil)
	requireSuccess(t, usersResponse, http.StatusOK)
	var users []model.User
	decodeJSON(t, usersResponse.Data, &users)
	if len(users) < 3 {
		t.Fatalf("expected seeded users, got %d", len(users))
	}
	assertSensitiveFieldsAbsent(t, usersResponse.Data)

	pageResponse := server.request(
		t,
		http.MethodGet,
		"/api/v1/admin/operations/orders?page=1&limit=1&status=paid&payment_status=paid",
		admin.Token,
		"",
		nil,
	)
	requireSuccess(t, pageResponse, http.StatusOK)
	var page model.AdminOrderPage
	decodeJSON(t, pageResponse.Data, &page)
	if len(page.Items) != 1 || page.Items[0].ID != order.ID || page.Meta.Total != 1 ||
		page.Meta.Page != 1 || page.Meta.Limit != 1 || page.Meta.TotalPages != 1 {
		t.Fatalf("unexpected admin order page: %+v", page)
	}
	assertSensitiveFieldsAbsent(t, pageResponse.Data)

	invalidFilter := server.request(
		t,
		http.MethodGet,
		"/api/v1/admin/operations/orders?status=not-a-status",
		admin.Token,
		"",
		nil,
	)
	requireError(t, invalidFilter, http.StatusBadRequest, "bad_request")
	summary := server.request(t, http.MethodGet, "/api/v1/admin/operations/summary", admin.Token, "", nil)
	requireSuccess(t, summary, http.StatusOK)
	var summaryData model.AdminOperationsSummary
	decodeJSON(t, summary.Data, &summaryData)
	if summaryData.Orders.Total != 1 || summaryData.Orders.PaidGMVSatang != order.TotalSatang {
		t.Fatalf("unexpected operations summary: %+v", summaryData)
	}

	createAdmin := server.request(t, http.MethodPost, "/api/v1/admin/admin-accounts", admin.Token, "", map[string]any{
		"name": "Delegated", "lastname": "Admin", "email": "delegated.admin@example.com",
		"password": "AdminPassword123",
	})
	requireSuccess(t, createAdmin, http.StatusCreated)
	var delegatedUser model.User
	decodeJSON(t, createAdmin.Data, &delegatedUser)
	if len(delegatedUser.Role) != 1 || delegatedUser.Role[0] != "admin" {
		t.Fatalf("delegated admin received unexpected roles: %v", delegatedUser.Role)
	}
	assertSensitiveFieldsAbsent(t, createAdmin.Data)
	delegated := login(t, server, delegatedUser.Email, "AdminPassword123")
	managerDenied := server.request(t, http.MethodPost, "/api/v1/admin/admin-accounts", delegated.Token, "", map[string]any{
		"name": "Nested", "lastname": "Admin", "email": "nested.admin@example.com",
		"password": "AdminPassword123",
	})
	requireError(t, managerDenied, http.StatusForbidden, "forbidden")

	selfBan := server.request(
		t,
		http.MethodPut,
		"/api/v1/admin/users/"+admin.User.ID.Hex()+"/ban",
		admin.Token,
		"",
		map[string]any{"banned": true},
	)
	requireError(t, selfBan, http.StatusForbidden, "forbidden")

	banCustomer := server.request(
		t,
		http.MethodPut,
		"/api/v1/admin/users/"+customer.User.ID.Hex()+"/ban",
		admin.Token,
		"",
		map[string]any{"banned": true},
	)
	requireSuccess(t, banCustomer, http.StatusOK)
	bannedToken := server.request(t, http.MethodGet, "/api/v1/orders", customer.Token, "", nil)
	requireError(t, bannedToken, http.StatusForbidden, "forbidden")

	audit := server.request(
		t,
		http.MethodGet,
		"/api/v1/admin/audit-logs?page=1&limit=10&reference="+banCustomer.RequestID,
		admin.Token,
		"",
		nil,
	)
	requireSuccess(t, audit, http.StatusOK)
	var auditPage model.AdminAuditPage
	decodeJSON(t, audit.Data, &auditPage)
	if len(auditPage.Items) != 1 || auditPage.Items[0].Action != "user.ban_changed" ||
		auditPage.Items[0].RequestID != banCustomer.RequestID {
		t.Fatalf("unexpected correlated audit page: %+v", auditPage)
	}

	deleted := server.request(
		t,
		http.MethodDelete,
		"/api/v1/admin/products/"+product.ID.Hex(),
		admin.Token,
		"",
		nil,
	)
	requireSuccess(t, deleted, http.StatusOK)
	missingProduct := server.request(t, http.MethodGet, "/api/v1/products/"+product.ID.Hex(), "", "", nil)
	requireError(t, missingProduct, http.StatusNotFound, "not_found")
}

func TestConcurrentCheckoutsCannotOversell(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	draft := validProduct("Single Stock Concurrency Product", 125)
	draft["stock"] = 1
	product := createProduct(t, server, seller.Token, draft)

	customerEmails := []string{
		"concurrent.one@example.com",
		"concurrent.two@example.com",
	}
	sessions := make([]sessionData, 0, len(customerEmails))
	for _, email := range customerEmails {
		user := registerCustomer(t, server, email)
		session := login(t, server, user.Email, testPassword)
		added := server.request(
			t,
			http.MethodPost,
			"/api/v1/cart/add",
			session.Token,
			"",
			map[string]any{"product_id": product.ID.Hex(), "quantity": 1},
		)
		requireSuccess(t, added, http.StatusOK)
		sessions = append(sessions, session)
	}

	start := make(chan struct{})
	type concurrentResult struct {
		response apiResponse
		err      error
	}
	responses := make(chan concurrentResult, len(sessions))
	for index, session := range sessions {
		index, session := index, session
		go func() {
			<-start
			response, err := server.concurrentRequest(
				t.Context(),
				http.MethodPost,
				"/api/v1/cart/checkout",
				session.Token,
				fmt.Sprintf("concurrent-checkout-%d", index+1),
				map[string]any{},
			)
			responses <- concurrentResult{response: response, err: err}
		}()
	}
	close(start)
	successes := 0
	stockFailures := 0
	for range sessions {
		result := <-responses
		if result.err != nil {
			t.Fatalf("concurrent checkout request: %v", result.err)
		}
		response := result.response
		switch response.status {
		case http.StatusOK:
			successes++
		case http.StatusBadRequest:
			if response.Code == "bad_request" {
				stockFailures++
			}
		default:
			t.Fatalf("unexpected concurrent checkout response: %d %s", response.status, response.body)
		}
	}
	if successes != 1 || stockFailures != 1 {
		t.Fatalf("concurrent results: successes=%d stock_failures=%d", successes, stockFailures)
	}
	var stored model.Product
	if err := server.database.Collection("products").FindOne(
		t.Context(), bson.M{"_id": product.ID},
	).Decode(&stored); err != nil {
		t.Fatalf("reload concurrent product: %v", err)
	}
	if stored.Stock != 0 {
		t.Fatalf("oversold product stock: got %d, want 0", stored.Stock)
	}
	reservationCount, err := server.database.Collection("stock_reservations").CountDocuments(
		t.Context(), bson.M{"product_id": product.ID},
	)
	if err != nil {
		t.Fatalf("count concurrent reservations: %v", err)
	}
	if reservationCount != 1 {
		t.Fatalf("reservation count = %d, want 1", reservationCount)
	}
}

func TestColdStartWorkersRecoverExpiredCheckout(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	draft := validProduct("Cold Start Recovery Product", 149)
	draft["stock"] = 1
	product := createProduct(t, server, seller.Token, draft)
	customerUser := registerCustomer(t, server, "cold.start.customer@example.com")
	customer := login(t, server, customerUser.Email, testPassword)
	added := server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 1,
	})
	requireSuccess(t, added, http.StatusOK)
	checkoutResponse := server.request(
		t,
		http.MethodPost,
		"/api/v1/cart/checkout",
		customer.Token,
		"cold-start-recovery-0001",
		map[string]any{},
	)
	requireSuccess(t, checkoutResponse, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, checkoutResponse.Data, &checkout)
	checkoutID, err := model.IDFromHex(checkout.CheckoutID)
	if err != nil {
		t.Fatalf("parse recovery checkout id: %v", err)
	}
	orderID, err := model.IDFromHex(checkout.OrderIDs[0])
	if err != nil {
		t.Fatalf("parse recovery order id: %v", err)
	}
	expiredAt := time.Now().UTC().Add(-time.Minute)
	if _, err := server.database.Collection("checkout_requests").UpdateOne(
		t.Context(),
		bson.M{"_id": checkoutID},
		bson.M{"$set": bson.M{"expires_at": expiredAt}},
	); err != nil {
		t.Fatalf("expire recovery checkout fixture: %v", err)
	}
	if _, err := server.database.Collection("stock_reservations").UpdateMany(
		t.Context(),
		bson.M{"checkout_id": checkoutID},
		bson.M{"$set": bson.M{"expires_at": expiredAt}},
	); err != nil {
		t.Fatalf("expire recovery reservation fixture: %v", err)
	}

	workerCtx, stopWorkers := context.WithCancel(t.Context())
	var workerGroup sync.WaitGroup
	for _, worker := range server.workers {
		workerGroup.Add(1)
		go func(run func(context.Context)) {
			defer workerGroup.Done()
			run(workerCtx)
		}(worker)
	}
	defer func() {
		stopWorkers()
		workerGroup.Wait()
	}()

	deadline := time.Now().Add(5 * time.Second)
	for {
		var reservation model.StockReservation
		reservationErr := server.database.Collection("stock_reservations").FindOne(
			t.Context(),
			bson.M{"checkout_id": checkoutID},
		).Decode(&reservation)
		var storedProduct model.Product
		productErr := server.database.Collection("products").FindOne(
			t.Context(),
			bson.M{"_id": product.ID},
		).Decode(&storedProduct)
		if reservationErr == nil && productErr == nil &&
			reservation.Status == model.StockReservationReleased && storedProduct.Stock == 1 {
			break
		}
		if time.Now().After(deadline) {
			t.Fatalf(
				"cold-start recovery timed out: reservation=%+v reservation_err=%v stock=%d product_err=%v",
				reservation,
				reservationErr,
				storedProduct.Stock,
				productErr,
			)
		}
		time.Sleep(25 * time.Millisecond)
	}

	var storedCheckout model.CheckoutRequest
	if err := server.database.Collection("checkout_requests").FindOne(
		t.Context(),
		bson.M{"_id": checkoutID},
	).Decode(&storedCheckout); err != nil {
		t.Fatalf("reload recovered checkout: %v", err)
	}
	var storedOrder model.Order
	if err := server.database.Collection("orders").FindOne(
		t.Context(),
		bson.M{"_id": orderID},
	).Decode(&storedOrder); err != nil {
		t.Fatalf("reload recovered order: %v", err)
	}
	if storedCheckout.PaymentStatus != model.PaymentStatusFailed ||
		storedOrder.PaymentStatus != model.PaymentStatusFailed ||
		storedOrder.Status != model.OrderStatusCancelled {
		t.Fatalf("cold-start payment state was not reconciled: checkout=%+v order=%+v", storedCheckout, storedOrder)
	}
}

func newIntegrationServer(t *testing.T) *integrationServer {
	return newIntegrationServerWithConfig(t, nil)
}

func newIntegrationServerWithConfig(
	t *testing.T,
	configure func(*config.Config),
) *integrationServer {
	t.Helper()
	uri := strings.TrimSpace(os.Getenv("MONGO_TEST_URI"))
	if uri == "" {
		t.Skip("MONGO_TEST_URI is not set; use scripts/test-integration.ps1")
	}

	gin.SetMode(gin.TestMode)
	// Not the clock: parts of the suite running side by side got equal names
	// and dropped each other's database.
	databaseName := "ecommerce_it_" + model.NewID().Hex()
	mongoDB, err := db.Connect(uri, databaseName, 20, 1, integrationClientTuning)
	if err != nil {
		t.Fatalf("connect to integration MongoDB: %v", err)
	}
	t.Cleanup(func() {
		// Takes milliseconds, unless a transaction was left open and keeps its locks.
		ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
		defer cancel()
		if err := mongoDB.Database.Drop(ctx); err != nil {
			t.Errorf("drop integration database %s: %v", databaseName, err)
		}
		if err := mongoDB.Client.Disconnect(ctx); err != nil {
			t.Errorf("disconnect integration MongoDB: %v", err)
		}
	})

	migrationCtx, cancelMigration := context.WithTimeout(t.Context(), 45*time.Second)
	defer cancelMigration()
	if err := db.RunMigrations(migrationCtx, mongoDB.Database); err != nil {
		t.Fatalf("run integration migrations: %v", err)
	}

	cfg := integrationConfig(uri, databaseName, t.TempDir())
	if configure != nil {
		configure(&cfg)
	}
	emails := &emailRecorder{}
	application, err := app.New(cfg, mongoDB, app.WithEmailSender(emails))
	if err != nil {
		t.Fatalf("build integration application: %v", err)
	}
	t.Cleanup(application.Close)
	// The production server's write timeout, when a test sets one.
	httpServer := httptest.NewUnstartedServer(application.Handler)
	httpServer.Config.WriteTimeout = cfg.HTTPWriteTimeout
	httpServer.Start()
	t.Cleanup(httpServer.Close)
	return &integrationServer{
		url:      httpServer.URL,
		client:   &http.Client{Timeout: 15 * time.Second},
		database: mongoDB.Database,
		workers:  append(application.Workers, application.BackgroundWorkers...),
		emails:   emails,
		mediaDir: cfg.MediaLocalDir,
	}
}

func integrationConfig(uri, databaseName, mediaDir string) config.Config {
	return config.Config{
		ReviewReminderDelay: 72 * time.Hour,
		CartReminderDelay:   72 * time.Hour,
		PointsDelay:         model.ReturnWindow,
		AppEnv:              "test",
		MongoURI:            uri,
		MongoDB:             databaseName,
		JWTSecret:           "integration-test-secret-not-for-production",
		MongoMaxPool:        20,
		MongoMinPool:        1,
		RequestTimeout:      10 * time.Second,
		RateLimitRPS:        10_000,
		RateLimitBurst:      10_000,
		AccessTokenTTL:      15 * time.Minute,
		RefreshTokenTTL:     24 * time.Hour,
		SeedDemoData:        true,
		AllowedOrigins:      []string{"http://localhost:4200"},
		PaymentProvider:     "mock",
		ServiceName:         "ecommerce-backend-integration",
		ServiceVersion:      "integration",
		MarketplaceBaseURL:  "http://localhost:4200",
		MediaStorage:        "local",
		MediaLocalDir:       mediaDir,
	}
}

// restartApplication builds a second application on the server's database
// and media directory, as a process restart would, so startup work such as
// seeding runs again. The server keeps serving requests.
func restartApplication(t *testing.T, server *integrationServer, configure func(*config.Config)) {
	t.Helper()
	uri := strings.TrimSpace(os.Getenv("MONGO_TEST_URI"))
	databaseName := server.database.Name()
	mongoDB, err := db.Connect(uri, databaseName, 20, 1, integrationClientTuning)
	if err != nil {
		t.Fatalf("reconnect to integration MongoDB: %v", err)
	}
	t.Cleanup(func() {
		ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
		defer cancel()
		if err := mongoDB.Client.Disconnect(ctx); err != nil {
			t.Errorf("disconnect restarted application: %v", err)
		}
	})
	cfg := integrationConfig(uri, databaseName, server.mediaDir)
	if configure != nil {
		configure(&cfg)
	}
	application, err := app.New(cfg, mongoDB, app.WithEmailSender(&emailRecorder{}))
	if err != nil {
		t.Fatalf("restart integration application: %v", err)
	}
	t.Cleanup(application.Close)
}

func (s *integrationServer) postStripeWebhook(
	t *testing.T,
	payload []byte,
	signature string,
) int {
	t.Helper()
	req, err := http.NewRequestWithContext(
		t.Context(), http.MethodPost, s.url+"/api/v1/payments/stripe/webhook",
		bytes.NewReader(payload),
	)
	if err != nil {
		t.Fatalf("build Stripe webhook request: %v", err)
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Stripe-Signature", signature)
	response, err := s.client.Do(req)
	if err != nil {
		t.Fatalf("execute Stripe webhook request: %v", err)
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		body, _ := io.ReadAll(response.Body)
		t.Logf("Stripe webhook response: %s", body)
	}
	return response.StatusCode
}

func signedStripeEvent(t *testing.T, secret string, value any) ([]byte, string) {
	t.Helper()
	payload, err := json.Marshal(value)
	if err != nil {
		t.Fatalf("marshal Stripe event: %v", err)
	}
	signed := stripewebhook.GenerateTestSignedPayload(&stripewebhook.UnsignedPayload{
		Payload: payload, Secret: secret,
	})
	return signed.Payload, signed.Header
}

func assertFindExplainUsesIndex(
	t *testing.T,
	database *mongo.Database,
	collection string,
	filter bson.M,
	sort bson.D,
	index string,
) {
	t.Helper()
	find := bson.D{
		{Key: "find", Value: collection},
		{Key: "filter", Value: filter},
		{Key: "hint", Value: index},
		{Key: "limit", Value: int64(20)},
	}
	if len(sort) > 0 {
		find = append(find, bson.E{Key: "sort", Value: sort})
	}
	var result struct {
		QueryPlanner   bson.M `bson:"queryPlanner"`
		ExecutionStats struct {
			Returned     int64 `bson:"nReturned"`
			KeysExamined int64 `bson:"totalKeysExamined"`
			DocsExamined int64 `bson:"totalDocsExamined"`
		} `bson:"executionStats"`
	}
	if err := database.RunCommand(t.Context(), bson.D{
		{Key: "explain", Value: find},
		{Key: "verbosity", Value: "executionStats"},
	}).Decode(&result); err != nil {
		t.Fatalf("explain %s with %s: %v", collection, index, err)
	}
	plan, err := bson.MarshalExtJSON(result.QueryPlanner, false, false)
	if err != nil {
		t.Fatalf("marshal %s query plan: %v", collection, err)
	}
	planText := string(plan)
	if !strings.Contains(planText, `"indexName":"`+index+`"`) {
		t.Fatalf("%s plan did not use %s: %s", collection, index, planText)
	}
	if strings.Contains(planText, `"stage":"COLLSCAN"`) {
		t.Fatalf("%s plan contains COLLSCAN: %s", collection, planText)
	}
	t.Logf(
		"%s uses %s: returned=%d keys_examined=%d docs_examined=%d",
		collection,
		index,
		result.ExecutionStats.Returned,
		result.ExecutionStats.KeysExamined,
		result.ExecutionStats.DocsExamined,
	)
}

func (s *integrationServer) request(
	t *testing.T,
	method string,
	path string,
	token string,
	idempotencyKey string,
	body any,
) apiResponse {
	t.Helper()
	var reader io.Reader
	if body != nil {
		payload, err := json.Marshal(body)
		if err != nil {
			t.Fatalf("marshal request body: %v", err)
		}
		reader = bytes.NewReader(payload)
	}
	req, err := http.NewRequestWithContext(t.Context(), method, s.url+path, reader)
	if err != nil {
		t.Fatalf("build %s %s: %v", method, path, err)
	}
	if body != nil {
		req.Header.Set("Content-Type", "application/json")
	}
	if token != "" {
		req.Header.Set("Authorization", "Bearer "+token)
	}
	if idempotencyKey != "" {
		req.Header.Set("Idempotency-Key", idempotencyKey)
	}
	if s.language != "" {
		req.Header.Set("Accept-Language", s.language)
	}
	response, err := s.client.Do(req)
	if err != nil {
		t.Fatalf("execute %s %s: %v", method, path, err)
	}
	defer response.Body.Close()
	payload, err := io.ReadAll(response.Body)
	if err != nil {
		t.Fatalf("read %s %s response: %v", method, path, err)
	}
	result := apiResponse{status: response.StatusCode, body: payload, header: response.Header}
	if err := json.Unmarshal(payload, &result.apiEnvelope); err != nil {
		t.Fatalf("decode %s %s response (%d): %v\n%s", method, path, response.StatusCode, err, payload)
	}
	if result.RequestID == "" {
		result.RequestID = response.Header.Get(adaptermiddleware.RequestIDHeader)
	}
	if result.TraceID == "" {
		result.TraceID = response.Header.Get(adaptermiddleware.TraceIDHeader)
	}
	return result
}

func (s *integrationServer) concurrentRequest(
	ctx context.Context,
	method, path, token, idempotencyKey string,
	body any,
) (apiResponse, error) {
	var reader io.Reader
	if body != nil {
		payload, err := json.Marshal(body)
		if err != nil {
			return apiResponse{}, fmt.Errorf("marshal request body: %w", err)
		}
		reader = bytes.NewReader(payload)
	}
	request, err := http.NewRequestWithContext(ctx, method, s.url+path, reader)
	if err != nil {
		return apiResponse{}, fmt.Errorf("build request: %w", err)
	}
	if body != nil {
		request.Header.Set("Content-Type", "application/json")
	}
	request.Header.Set("Authorization", "Bearer "+token)
	request.Header.Set("Idempotency-Key", idempotencyKey)
	response, err := s.client.Do(request)
	if err != nil {
		return apiResponse{}, fmt.Errorf("execute request: %w", err)
	}
	defer response.Body.Close()
	payload, err := io.ReadAll(response.Body)
	if err != nil {
		return apiResponse{}, fmt.Errorf("read response: %w", err)
	}
	result := apiResponse{status: response.StatusCode, body: payload}
	if err := json.Unmarshal(payload, &result.apiEnvelope); err != nil {
		return apiResponse{}, fmt.Errorf("decode response: %w", err)
	}
	return result, nil
}

func login(t *testing.T, server *integrationServer, email, password string) sessionData {
	t.Helper()
	response := server.request(t, http.MethodPost, "/api/v1/auth/login", "", "", map[string]any{
		"email": email, "password": password,
	})
	requireSuccess(t, response, http.StatusOK)
	var session sessionData
	decodeJSON(t, response.Data, &session)
	if session.Token == "" || session.User.ID.IsZero() {
		t.Fatalf("invalid login DTO: %s", response.body)
	}
	assertSensitiveFieldsAbsent(t, response.Data)
	return session
}

func registerCustomer(t *testing.T, server *integrationServer, email string) model.User {
	t.Helper()
	response := server.request(t, http.MethodPost, "/api/v1/auth/register", "", "", map[string]any{
		"name": "Other", "lastname": "Customer", "age": 30,
		"gender": "Other", "email": email, "address": "Bangkok",
		"password": testPassword, "confirm_password": testPassword,
		"accept_privacy_policy": true, "privacy_policy_version": model.PrivacyPolicyVersion,
	})
	requireSuccess(t, response, http.StatusCreated)
	var user model.User
	decodeJSON(t, response.Data, &user)
	return user
}

func validProduct(name string, price float64) map[string]any {
	return map[string]any{
		"name": name, "description": "Integration contract fixture",
		"price": price, "stock": 10, "category": "Integration",
		"images": []string{"https://example.test/product.png"},
	}
}

func createProduct(
	t *testing.T,
	server *integrationServer,
	token string,
	draft map[string]any,
) model.Product {
	t.Helper()
	response := server.request(t, http.MethodPost, "/api/v1/products", token, "", draft)
	requireSuccess(t, response, http.StatusCreated)
	var product model.Product
	decodeJSON(t, response.Data, &product)
	if product.ID.IsZero() || product.SellerID.IsZero() || product.Name == "" {
		t.Fatalf("invalid product DTO: %s", response.body)
	}
	return product
}

func createPaidOrder(
	t *testing.T,
	server *integrationServer,
	seller sessionData,
	customer sessionData,
	productName string,
) (model.Product, model.Order) {
	t.Helper()
	product := createProduct(t, server, seller.Token, validProduct(productName, 125.75))
	added := server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 1,
	})
	requireSuccess(t, added, http.StatusOK)
	checkout := server.request(
		t,
		http.MethodPost,
		"/api/v1/cart/checkout",
		customer.Token,
		"integration-admin-order-0001",
		map[string]any{},
	)
	requireSuccess(t, checkout, http.StatusOK)
	var checkoutResult checkoutData
	decodeJSON(t, checkout.Data, &checkoutResult)
	confirmed := server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "", map[string]any{
		"reference": checkoutResult.Payment.Reference,
	})
	requireSuccess(t, confirmed, http.StatusOK)
	ordersResponse := server.request(t, http.MethodGet, "/api/v1/orders", customer.Token, "", nil)
	requireSuccess(t, ordersResponse, http.StatusOK)
	var orders []model.Order
	decodeJSON(t, ordersResponse.Data, &orders)
	if len(orders) != 1 {
		t.Fatalf("expected one paid order, got %d", len(orders))
	}
	return product, orders[0]
}

func requireSuccess(t *testing.T, response apiResponse, status int) {
	t.Helper()
	if response.status != status {
		t.Fatalf("status = %d, want %d: %s", response.status, status, response.body)
	}
	if len(response.Data) == 0 || response.Message == "" {
		t.Fatalf("success envelope missing data or message: %s", response.body)
	}
	if len(response.Error) != 0 || response.Code != "" {
		t.Fatalf("success envelope unexpectedly contains an error: %s", response.body)
	}
}

func requireError(t *testing.T, response apiResponse, status int, code string) {
	t.Helper()
	if response.status != status {
		t.Fatalf("status = %d, want %d: %s", response.status, status, response.body)
	}
	if response.Code != code || len(response.Error) == 0 {
		t.Fatalf("error contract = code %q/error %s, want %q: %s", response.Code, response.Error, code, response.body)
	}
	if response.RequestID == "" {
		t.Fatalf("error response missing request_id: %s", response.body)
	}
	if len(response.Data) != 0 || response.Message != "" {
		t.Fatalf("error response unexpectedly contains success fields: %s", response.body)
	}
}

func assertSensitiveFieldsAbsent(t *testing.T, payload []byte) {
	t.Helper()
	text := strings.ToLower(string(payload))
	for _, field := range []string{"\"password\"", "\"token_hash\"", "\"idempotency_key\""} {
		if strings.Contains(text, field) {
			t.Fatalf("sensitive field %s leaked in response: %s", field, payload)
		}
	}
}

func decodeJSON(t *testing.T, payload []byte, target any) {
	t.Helper()
	if err := json.Unmarshal(payload, target); err != nil {
		t.Fatalf("decode JSON contract: %v\n%s", err, payload)
	}
}

func TestAddressBookCheckoutSnapshotAndLegacyProfileSync(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Address Book Lamp", 250))
	registered := registerCustomer(t, server, "address.book@example.com")
	customer := login(t, server, registered.Email, testPassword)
	listAddresses := func() []model.Address {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/users/me/addresses", customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var book []model.Address
		decodeJSON(t, response.Data, &book)
		return book
	}

	// Registration seeds the book from the free-text address.
	book := listAddresses()
	if len(book) != 1 || book[0].Line1 != "Bangkok" || !book[0].IsDefault || !book[0].NeedsReview {
		t.Fatalf("registration should seed one default entry needing review: %+v", book)
	}
	legacyID := book[0].ID

	invalid := server.request(t, http.MethodPost, "/api/v1/users/me/addresses", customer.Token, "", map[string]any{
		"recipient_name": "Ada", "phone": "123", "line1": "x", "postal_code": "1",
	})
	requireError(t, invalid, http.StatusBadRequest, "validation_error")
	var fields map[string]string
	decodeJSON(t, invalid.Error, &fields)
	for _, field := range []string{"phone", "postal_code", "subdistrict", "district", "province"} {
		if fields[field] == "" {
			t.Fatalf("missing %s validation error: %s", field, invalid.body)
		}
	}

	homeBody := map[string]any{
		"recipient_name": "Ada Lovelace", "phone": "081-234-5678",
		"line1": "99/1 Sukhumvit Rd", "subdistrict": "Khlong Toei", "district": "Khlong Toei",
		"province": "Bangkok", "postal_code": "10110", "is_default": true,
	}
	created := server.request(t, http.MethodPost, "/api/v1/users/me/addresses", customer.Token, "", homeBody)
	requireSuccess(t, created, http.StatusCreated)
	var home model.Address
	decodeJSON(t, created.Data, &home)
	if !home.IsDefault || home.NeedsReview || home.Phone != "0812345678" {
		t.Fatalf("complete entry should be default with a normalized phone: %+v", home)
	}
	me := server.request(t, http.MethodGet, "/api/v1/users/me", customer.Token, "", nil)
	requireSuccess(t, me, http.StatusOK)
	var profile model.User
	decodeJSON(t, me.Data, &profile)
	if profile.Address != home.Formatted() {
		t.Fatalf("legacy address should mirror the default entry, got %q", profile.Address)
	}
	if strings.Contains(string(me.Data), "0812345678") || strings.Contains(string(me.Data), "addresses") {
		t.Fatalf("user record must not expose the address book: %s", me.Data)
	}
	if book = listAddresses(); len(book) != 2 || book[0].ID != home.ID {
		t.Fatalf("default entry should be listed first: %+v", book)
	}

	// Check out to the non-default legacy entry and keep that snapshot.
	added := server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 1,
	})
	requireSuccess(t, added, http.StatusOK)
	badID := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token,
		"address-checkout-bad-01", map[string]any{"address_id": "not-an-id"})
	requireError(t, badID, http.StatusBadRequest, "validation_error")
	unknown := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token,
		"address-checkout-unknown", map[string]any{"address_id": model.NewID().Hex()})
	requireError(t, unknown, http.StatusNotFound, "not_found")

	checkoutResponse := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token,
		"address-checkout-0001", map[string]any{"address_id": legacyID.Hex()})
	requireSuccess(t, checkoutResponse, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, checkoutResponse.Data, &checkout)
	readOrder := func() model.Order {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/orders/"+checkout.OrderIDs[0], customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var order model.Order
		decodeJSON(t, response.Data, &order)
		return order
	}
	order := readOrder()
	if order.ShippingAddress == nil || order.ShippingAddress.AddressID != legacyID ||
		order.ShippingAddress.Line1 != "Bangkok" || order.DeliveryAddress != "Bangkok" {
		t.Fatalf("order should snapshot the chosen entry: %+v %q", order.ShippingAddress, order.DeliveryAddress)
	}

	completed := maps.Clone(homeBody)
	completed["line1"], completed["is_default"] = "500 Rama IV Rd", false
	updated := server.request(t, http.MethodPut, "/api/v1/users/me/addresses/"+legacyID.Hex(),
		customer.Token, "", completed)
	requireSuccess(t, updated, http.StatusOK)
	if order = readOrder(); order.ShippingAddress.Line1 != "Bangkok" {
		t.Fatalf("editing the book must not change an existing order: %+v", order.ShippingAddress)
	}

	// Address-book clients omit the legacy field; the book is untouched.
	nameOnly := server.request(t, http.MethodPut, "/api/v1/users/me", customer.Token, "", map[string]any{
		"name": "Renamed", "lastname": "Customer", "age": 30, "gender": "Other",
	})
	requireSuccess(t, nameOnly, http.StatusOK)
	decodeJSON(t, nameOnly.Data, &profile)
	if profile.Name != "Renamed" || profile.Address != home.Formatted() {
		t.Fatalf("profile edit without address should keep the mirror: %+v", profile)
	}
	if book = listAddresses(); book[0].ID != home.ID || book[0].PostalCode != "10110" {
		t.Fatalf("profile edit without address must not change the book: %+v", book[0])
	}

	// Older clients still edit the single profile address.
	profileEdit := server.request(t, http.MethodPut, "/api/v1/users/me", customer.Token, "", map[string]any{
		"name": "Other", "lastname": "Customer", "age": 30, "gender": "Other",
		"address": "77 Charoen Krung Rd, Bangkok",
	})
	requireSuccess(t, profileEdit, http.StatusOK)
	book = listAddresses()
	if book[0].ID != home.ID || book[0].Line1 != "77 Charoen Krung Rd, Bangkok" ||
		book[0].Phone != "0812345678" || !book[0].NeedsReview {
		t.Fatalf("legacy profile edit should update the default entry's location: %+v", book[0])
	}

	defaulted := server.request(t, http.MethodPut, "/api/v1/users/me/addresses/"+legacyID.Hex()+"/default",
		customer.Token, "", nil)
	requireSuccess(t, defaulted, http.StatusOK)
	deleted := server.request(t, http.MethodDelete, "/api/v1/users/me/addresses/"+legacyID.Hex(),
		customer.Token, "", nil)
	requireSuccess(t, deleted, http.StatusOK)
	decodeJSON(t, deleted.Data, &book)
	if len(book) != 1 || book[0].ID != home.ID || !book[0].IsDefault {
		t.Fatalf("deleting the default should promote the remaining entry: %+v", book)
	}

	// Another customer cannot address someone else's entry.
	other := login(t, server, registerCustomer(t, server, "address.other@example.com").Email, testPassword)
	foreign := server.request(t, http.MethodDelete, "/api/v1/users/me/addresses/"+home.ID.Hex(),
		other.Token, "", nil)
	requireError(t, foreign, http.StatusNotFound, "not_found")
}

// emailRecorder captures outbound email so tests can read emailed codes.
type emailRecorder struct {
	mu   sync.Mutex
	sent []model.EmailMessage
}

func (r *emailRecorder) Send(_ context.Context, message model.EmailMessage) error {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.sent = append(r.sent, message)
	return nil
}

func (r *emailRecorder) count(to string) int {
	r.mu.Lock()
	defer r.mu.Unlock()
	count := 0
	for _, message := range r.sent {
		if message.To == to {
			count++
		}
	}
	return count
}

// latestCode returns the 6-digit code from the newest email to the address.
func (r *emailRecorder) latestCode(t *testing.T, to string) string {
	t.Helper()
	r.mu.Lock()
	defer r.mu.Unlock()
	for i := len(r.sent) - 1; i >= 0; i-- {
		if r.sent[i].To == to {
			if code := regexp.MustCompile(`\b[0-9]{6}\b`).FindString(r.sent[i].Text); code != "" {
				return code
			}
		}
	}
	t.Fatalf("no emailed code for %s", to)
	return ""
}

func TestEmailedCodesResetPasswordAndVerifyEmail(t *testing.T) {
	server := newIntegrationServer(t)
	const email = "emailed.codes@example.com"
	registerCustomer(t, server, email)
	oldSession := login(t, server, email, testPassword)

	// The response is the same whether or not an account exists.
	unknown := server.request(t, http.MethodPost, "/api/v1/auth/password/forgot", "", "", map[string]any{
		"email": "nobody.here@example.com",
	})
	requireSuccess(t, unknown, http.StatusAccepted)
	forgot := server.request(t, http.MethodPost, "/api/v1/auth/password/forgot", "", "", map[string]any{
		"email": email,
	})
	requireSuccess(t, forgot, http.StatusAccepted)
	if server.emails.count("nobody.here@example.com") != 0 || server.emails.count(email) != 1 {
		t.Fatal("only the existing account should receive a reset email")
	}
	code := server.emails.latestCode(t, email)
	wrong := "000000"
	if code == wrong {
		wrong = "111111"
	}

	badCode := server.request(t, http.MethodPost, "/api/v1/auth/password/reset", "", "", map[string]any{
		"email": email, "code": wrong, "new_password": "N3w-Password",
	})
	requireError(t, badCode, http.StatusBadRequest, "validation_error")
	weak := server.request(t, http.MethodPost, "/api/v1/auth/password/reset", "", "", map[string]any{
		"email": email, "code": code, "new_password": "short",
	})
	requireError(t, weak, http.StatusBadRequest, "validation_error")
	reset := server.request(t, http.MethodPost, "/api/v1/auth/password/reset", "", "", map[string]any{
		"email": email, "code": code, "new_password": "N3w-Password",
	})
	requireSuccess(t, reset, http.StatusOK)
	reused := server.request(t, http.MethodPost, "/api/v1/auth/password/reset", "", "", map[string]any{
		"email": email, "code": code, "new_password": "An0ther-Pass",
	})
	requireError(t, reused, http.StatusBadRequest, "validation_error")

	staleRefresh := server.request(t, http.MethodPost, "/api/v1/auth/refresh", "", "", map[string]any{
		"refresh_token": oldSession.RefreshToken,
	})
	requireError(t, staleRefresh, http.StatusUnauthorized, "unauthorized")
	renewed := login(t, server, email, "N3w-Password")
	if !renewed.User.EmailVerified {
		t.Fatal("a completed reset should mark the email verified")
	}

	// Email verification gates seller applications.
	const sellerEmail = "verify.me@example.com"
	registerCustomer(t, server, sellerEmail)
	applicant := login(t, server, sellerEmail, testPassword)
	application := map[string]any{"shop_name": "Verified Shop", "shop_location": "Bangkok", "tax_payer_number": "1234567890"}
	blocked := server.request(t, http.MethodPost, "/api/v1/users/seller-apply", applicant.Token, "", application)
	requireError(t, blocked, http.StatusForbidden, "email_not_verified")

	sent := server.request(t, http.MethodPost, "/api/v1/users/me/email/verification", applicant.Token, "", nil)
	requireSuccess(t, sent, http.StatusAccepted)
	tooSoon := server.request(t, http.MethodPost, "/api/v1/users/me/email/verification", applicant.Token, "", nil)
	requireError(t, tooSoon, http.StatusTooManyRequests, "rate_limited")

	// After the cooldown, a resend replaces the stored code in place (the
	// upsert keeps the document's _id) and the previous code stops working.
	firstCode := server.emails.latestCode(t, sellerEmail)
	if _, err := server.database.Collection("account_codes").UpdateMany(
		t.Context(), bson.M{}, bson.M{"$set": bson.M{"created_at": time.Now().Add(-2 * time.Minute)}},
	); err != nil {
		t.Fatalf("age stored codes: %v", err)
	}
	resent := server.request(t, http.MethodPost, "/api/v1/users/me/email/verification", applicant.Token, "", nil)
	requireSuccess(t, resent, http.StatusAccepted)
	secondCode := server.emails.latestCode(t, sellerEmail)
	stored, err := server.database.Collection("account_codes").CountDocuments(
		t.Context(), bson.M{"purpose": model.AccountCodeEmailVerification},
	)
	if err != nil || stored != 1 {
		t.Fatalf("expected one stored verification code, got %d (%v)", stored, err)
	}
	if secondCode != firstCode {
		stale := server.request(t, http.MethodPost, "/api/v1/users/me/email/verify", applicant.Token, "", map[string]any{
			"code": firstCode,
		})
		requireError(t, stale, http.StatusBadRequest, "validation_error")
	}
	verified := server.request(t, http.MethodPost, "/api/v1/users/me/email/verify", applicant.Token, "", map[string]any{
		"code": secondCode,
	})
	requireSuccess(t, verified, http.StatusOK)
	assertSensitiveFieldsAbsent(t, verified.Data)
	var user model.User
	decodeJSON(t, verified.Data, &user)
	if !user.EmailVerified {
		t.Fatalf("verify should return the verified user: %s", verified.Data)
	}
	allowed := server.request(t, http.MethodPost, "/api/v1/users/seller-apply", applicant.Token, "", application)
	requireSuccess(t, allowed, http.StatusOK)
}

func TestCustomerDeletesAccount(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	const email = "delete.me@example.com"
	customerUser := registerCustomer(t, server, email)
	customer := login(t, server, email, testPassword)

	product, order := createPaidOrder(t, server, seller, customer, "Deletion Lamp")
	wishlisted := server.request(t, http.MethodPut, "/api/v1/wishlist/"+product.ID.Hex(), customer.Token, "", nil)
	requireSuccess(t, wishlisted, http.StatusOK)
	followed := server.request(t, http.MethodPut, "/api/v1/sellers/"+seller.User.ID.Hex()+"/follow", customer.Token, "", nil)
	requireSuccess(t, followed, http.StatusOK)
	added := server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 1,
	})
	requireSuccess(t, added, http.StatusOK)
	counters := func() (int64, int64) {
		t.Helper()
		productResponse := server.request(t, http.MethodGet, "/api/v1/products/"+product.ID.Hex(), "", "", nil)
		requireSuccess(t, productResponse, http.StatusOK)
		var current model.Product
		decodeJSON(t, productResponse.Data, &current)
		profileResponse := server.request(t, http.MethodGet, "/api/v1/sellers/"+seller.User.ID.Hex(), "", "", nil)
		requireSuccess(t, profileResponse, http.StatusOK)
		var profile struct {
			FollowerCount int64 `json:"follower_count"`
		}
		decodeJSON(t, profileResponse.Data, &profile)
		return current.WishlistCount, profile.FollowerCount
	}
	wishlistBefore, followersBefore := counters()

	wrong := server.request(t, http.MethodDelete, "/api/v1/users/me", customer.Token, "", map[string]any{"password": "wrong-pass1"})
	requireError(t, wrong, http.StatusBadRequest, "validation_error")
	blocked := server.request(t, http.MethodDelete, "/api/v1/users/me", customer.Token, "", map[string]any{"password": testPassword})
	requireError(t, blocked, http.StatusConflict, "account_has_open_activity")

	fulfillment := "/api/v1/seller/orders/" + order.ID.Hex() + "/fulfillment"
	for _, step := range []map[string]any{
		{"status": model.OrderStatusProcessing},
		{"status": model.OrderStatusShipped, "tracking_carrier": "Integration Express", "tracking_number": "TRACK-DEL"},
		{"status": model.OrderStatusDelivered},
	} {
		requireSuccess(t, server.request(t, http.MethodPut, fulfillment, seller.Token, "", step), http.StatusOK)
	}

	deleted := server.request(t, http.MethodDelete, "/api/v1/users/me", customer.Token, "", map[string]any{"password": testPassword})
	requireSuccess(t, deleted, http.StatusOK)

	// The session and the credentials are gone; the email is free again.
	requireError(t, server.request(t, http.MethodGet, "/api/v1/users/me", customer.Token, "", nil), http.StatusUnauthorized, "unauthorized")
	requireError(t, server.request(t, http.MethodPost, "/api/v1/auth/refresh", "", "", map[string]any{
		"refresh_token": customer.RefreshToken,
	}), http.StatusUnauthorized, "unauthorized")
	requireError(t, server.request(t, http.MethodPost, "/api/v1/auth/login", "", "", map[string]any{
		"email": email, "password": testPassword,
	}), http.StatusUnauthorized, "unauthorized")
	registerCustomer(t, server, email)

	// Counters drop with the removed wishlist entry and follow.
	wishlistAfter, followersAfter := counters()
	if wishlistAfter != wishlistBefore-1 || followersAfter != followersBefore-1 {
		t.Fatalf("counters: wishlist %d->%d followers %d->%d", wishlistBefore, wishlistAfter, followersBefore, followersAfter)
	}

	// The seller keeps the order with the customer anonymized.
	sellerOrders := server.request(t, http.MethodGet, "/api/v1/seller/orders", seller.Token, "", nil)
	requireSuccess(t, sellerOrders, http.StatusOK)
	var orders []model.Order
	decodeJSON(t, sellerOrders.Data, &orders)
	var kept *model.Order
	for i := range orders {
		if orders[i].ID == order.ID {
			kept = &orders[i]
		}
	}
	if kept == nil || kept.CustomerName != "Deleted user" || kept.Status != model.OrderStatusDelivered ||
		kept.ShippingAddress == nil || kept.ShippingAddress.Phone != "" ||
		kept.ShippingAddress.RecipientName != "Deleted user" || kept.ShippingAddress.Line1 == "" {
		t.Fatalf("retained order should be anonymized but kept: %+v", kept)
	}

	// No per-user data remains in the erased collections.
	for _, collection := range []string{"carts", "wishlists", "seller_follows", "notifications", "refresh_tokens", "recently_viewed"} {
		count, err := server.database.Collection(collection).CountDocuments(t.Context(), bson.M{"user_id": customerUser.ID})
		if err != nil || count != 0 {
			t.Fatalf("%s still has %d documents for the deleted user (%v)", collection, count, err)
		}
	}
	var stored bson.M
	if err := server.database.Collection("users").FindOne(t.Context(), bson.M{"_id": customerUser.ID}).Decode(&stored); err != nil {
		t.Fatal(err)
	}
	if stored["email"] == email || stored["name"] != "Deleted" || stored["deleted_at"] == nil || stored["address"] != "" ||
		len(stored["consents"].(bson.A)) != 0 {
		t.Fatalf("user record not anonymized: %v", stored)
	}

	// Sellers are offboarded through support.
	sellerDelete := server.request(t, http.MethodDelete, "/api/v1/users/me", seller.Token, "", map[string]any{"password": testPassword})
	requireError(t, sellerDelete, http.StatusConflict, "seller_account_deletion")
}

// Seeded demo accounts stand in for registered users, so they carry the
// same consents registration records: the current policy accepted and
// marketing left off.
func TestSeededDemoUsersAcceptedCurrentPrivacyPolicy(t *testing.T) {
	server := newIntegrationServer(t)
	for _, email := range []string{testCustomerEmail, testSellerEmail, testAdminEmail} {
		session := login(t, server, email, testPassword)
		response := server.request(t, http.MethodGet, "/api/v1/users/me/consents", session.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var state model.ConsentState
		decodeJSON(t, response.Data, &state)
		if !state.PrivacyPolicyAccepted || state.Marketing ||
			state.PrivacyPolicyVersion != model.PrivacyPolicyVersion {
			t.Fatalf("%s consents = %+v, want current policy accepted and marketing off", email, state)
		}
	}
}

func TestPrivacyConsentsAndPersonalDataExport(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	const email = "privacy.customer@example.com"
	customerUser := registerCustomer(t, server, email)
	customer := login(t, server, email, testPassword)

	// Registration recorded the policy acceptance and marketing left off.
	consents := func() model.ConsentState {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/users/me/consents", customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var state model.ConsentState
		decodeJSON(t, response.Data, &state)
		return state
	}
	if state := consents(); !state.PrivacyPolicyAccepted || state.Marketing ||
		state.PrivacyPolicyVersion != model.PrivacyPolicyVersion || len(state.Consents) != 2 {
		t.Fatalf("unexpected consents after registration: %+v", state)
	}
	if len(customerUser.Consents) != 2 {
		t.Fatalf("the registered user should carry its consents: %+v", customerUser.Consents)
	}

	updated := server.request(t, http.MethodPut, "/api/v1/users/me/consents", customer.Token, "", map[string]any{"marketing": true})
	requireSuccess(t, updated, http.StatusOK)
	if state := consents(); !state.Marketing || !state.PrivacyPolicyAccepted {
		t.Fatalf("marketing opt-in was not stored: %+v", state)
	}
	requireError(t, server.request(t, http.MethodPut, "/api/v1/users/me/consents", customer.Token, "", map[string]any{}),
		http.StatusBadRequest, "validation_error")
	requireError(t, server.request(t, http.MethodPut, "/api/v1/users/me/consents", customer.Token, "", map[string]any{
		"accept_privacy_policy_version": "2020-01-01",
	}), http.StatusBadRequest, "validation_error")

	// An account created before consents existed has accepted nothing; it can
	// accept the current policy, and marketing stays off.
	if _, err := server.database.Collection("users").UpdateOne(t.Context(),
		bson.M{"_id": customerUser.ID}, bson.M{"$unset": bson.M{"consents": ""}},
	); err != nil {
		t.Fatal(err)
	}
	if state := consents(); state.PrivacyPolicyAccepted || state.Marketing {
		t.Fatalf("legacy account should report nothing accepted: %+v", state)
	}
	accepted := server.request(t, http.MethodPut, "/api/v1/users/me/consents", customer.Token, "", map[string]any{
		"accept_privacy_policy_version": model.PrivacyPolicyVersion,
	})
	requireSuccess(t, accepted, http.StatusOK)
	if state := consents(); !state.PrivacyPolicyAccepted || state.Marketing || len(state.Consents) != 1 {
		t.Fatalf("legacy acceptance not stored: %+v", state)
	}

	// The export holds the customer's records across collections.
	product, order := createPaidOrder(t, server, seller, customer, "Export Lamp")
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/wishlist/"+product.ID.Hex(), customer.Token, "", nil), http.StatusOK)
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/sellers/"+seller.User.ID.Hex()+"/follow", customer.Token, "", nil), http.StatusOK)

	exported := server.request(t, http.MethodGet, "/api/v1/users/me/export", customer.Token, "", nil)
	requireSuccess(t, exported, http.StatusOK)
	if got := exported.header.Get("Cache-Control"); got != "no-store" {
		t.Fatalf("export must not be cached, Cache-Control=%q", got)
	}
	if got := exported.header.Get("Content-Disposition"); !strings.Contains(got, "personal-data-") {
		t.Fatalf("unexpected Content-Disposition %q", got)
	}
	var export model.PersonalDataExport
	decodeJSON(t, exported.Data, &export)
	if export.FormatVersion != model.DataExportFormatVersion || export.Profile == nil || export.Profile.Email != email {
		t.Fatalf("unexpected export header/profile: %+v", export.Profile)
	}
	if len(export.Orders) != 1 || export.Orders[0].ID != order.ID {
		t.Fatalf("export orders = %+v, want %s", export.Orders, order.ID.Hex())
	}
	if len(export.Addresses) == 0 || len(export.Profile.Consents) != 1 {
		t.Fatalf("export is missing the address book or consents: %+v %+v", export.Addresses, export.Profile.Consents)
	}
	if len(export.Wishlist) != 1 || export.Wishlist[0].ProductID != product.ID {
		t.Fatalf("export wishlist = %+v", export.Wishlist)
	}
	if len(export.FollowedSellers) != 1 || export.FollowedSellers[0].SellerID != seller.User.ID {
		t.Fatalf("export follows = %+v", export.FollowedSellers)
	}
	var raw map[string]any
	decodeJSON(t, exported.Data, &raw)
	for _, list := range []string{"refund_requests", "support_tickets", "reviews", "recently_viewed", "notifications"} {
		if _, isList := raw[list].([]any); !isList {
			t.Fatalf("%s must be a list, got %v", list, raw[list])
		}
	}
	assertSensitiveFieldsAbsent(t, mustJSON(t, raw["profile"]))

	// Another customer's export contains none of it.
	other := registerCustomer(t, server, "privacy.other@example.com")
	otherSession := login(t, server, other.Email, testPassword)
	otherExport := server.request(t, http.MethodGet, "/api/v1/users/me/export", otherSession.Token, "", nil)
	requireSuccess(t, otherExport, http.StatusOK)
	var otherData model.PersonalDataExport
	decodeJSON(t, otherExport.Data, &otherData)
	if len(otherData.Orders) != 0 || len(otherData.Wishlist) != 0 || len(otherData.FollowedSellers) != 0 {
		t.Fatalf("another customer's export leaked data: %+v", otherData)
	}
}

func mustJSON(t *testing.T, value any) json.RawMessage {
	t.Helper()
	encoded, err := json.Marshal(value)
	if err != nil {
		t.Fatal(err)
	}
	return encoded
}

func TestCustomerCancelsAndPaysAgainForUnpaidOrders(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Unpaid Order Lamp", 120))

	checkoutUnpaid := func(key string) checkoutData {
		t.Helper()
		added := server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
			"product_id": product.ID.Hex(), "quantity": 2,
		})
		requireSuccess(t, added, http.StatusOK)
		response := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, key, map[string]any{})
		requireSuccess(t, response, http.StatusOK)
		var checkout checkoutData
		decodeJSON(t, response.Data, &checkout)
		if len(checkout.OrderIDs) != 1 || checkout.Payment.Reference == "" {
			t.Fatalf("unexpected checkout: %+v", checkout)
		}
		return checkout
	}
	productStock := func() int {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/products/"+product.ID.Hex(), "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var current model.Product
		decodeJSON(t, response.Data, &current)
		return current.Stock
	}
	orderPath := func(orderID, action string) string {
		return "/api/v1/orders/" + orderID + "/" + action
	}

	// Pay again returns the checkout's existing payment session.
	abandoned := checkoutUnpaid("integration-unpaid-order-0001")
	if stock := productStock(); stock != 8 {
		t.Fatalf("checkout should reserve two units, stock=%d", stock)
	}
	statusResponse := server.request(t, http.MethodGet, orderPath(abandoned.OrderIDs[0], "checkout-status"), customer.Token, "", nil)
	requireSuccess(t, statusResponse, http.StatusOK)
	var status model.CheckoutInventoryStatus
	decodeJSON(t, statusResponse.Data, &status)
	if len(status.OrderIDs) != 1 || status.OrderIDs[0].Hex() != abandoned.OrderIDs[0] {
		t.Fatalf("checkout status should list the checkout's orders: %+v", status.OrderIDs)
	}
	retry := server.request(t, http.MethodPost, orderPath(abandoned.OrderIDs[0], "payment"), customer.Token, "", nil)
	requireSuccess(t, retry, http.StatusOK)
	var retried checkoutData
	decodeJSON(t, retry.Data, &retried)
	if retried.Payment.Reference != abandoned.Payment.Reference ||
		retried.CheckoutID != abandoned.CheckoutID || len(retried.OrderIDs) != 1 {
		t.Fatalf("pay again should reuse the payment session: %+v", retried)
	}

	// Only the owner can cancel, and the id must be valid.
	requireError(t,
		server.request(t, http.MethodPost, orderPath(abandoned.OrderIDs[0], "cancel"), seller.Token, "", nil),
		http.StatusNotFound, "not_found")
	requireError(t,
		server.request(t, http.MethodPost, orderPath("not-an-id", "cancel"), customer.Token, "", nil),
		http.StatusBadRequest, "validation_error")

	requireError(t,
		server.request(t, http.MethodPost, orderPath(abandoned.OrderIDs[0], "cancel"), customer.Token, "",
			map[string]any{"reason": "bored"}),
		http.StatusBadRequest, "invalid_cancel_reason")
	cancel := server.request(t, http.MethodPost, orderPath(abandoned.OrderIDs[0], "cancel"), customer.Token, "",
		map[string]any{"reason": model.CancelReasonWrongAddress})
	requireSuccess(t, cancel, http.StatusOK)
	var cancelled struct {
		OrderIDs []string `json:"cancelled_order_ids"`
	}
	decodeJSON(t, cancel.Data, &cancelled)
	if len(cancelled.OrderIDs) != 1 || cancelled.OrderIDs[0] != abandoned.OrderIDs[0] {
		t.Fatalf("unexpected cancelled orders: %+v", cancelled)
	}
	if stock := productStock(); stock != 10 {
		t.Fatalf("cancel should restore the reserved units, stock=%d", stock)
	}
	orderResponse := server.request(t, http.MethodGet, "/api/v1/orders/"+abandoned.OrderIDs[0], customer.Token, "", nil)
	requireSuccess(t, orderResponse, http.StatusOK)
	var order model.Order
	decodeJSON(t, orderResponse.Data, &order)
	if order.Status != model.OrderStatusCancelled || order.PaymentStatus != model.PaymentStatusFailed ||
		order.CancelReason != model.CancelReasonWrongAddress {
		t.Fatalf("order should be cancelled: %+v", order)
	}
	analytics := server.request(t, http.MethodGet, "/api/v1/seller/analytics", seller.Token, "", nil)
	requireSuccess(t, analytics, http.StatusOK)
	var figures model.SellerAnalytics
	decodeJSON(t, analytics.Data, &figures)
	if len(figures.CancelReasons) != 1 ||
		figures.CancelReasons[0] != (model.CancelReasonOrders{Reason: model.CancelReasonWrongAddress, Orders: 1}) {
		t.Fatalf("the shop should see why: %+v", figures.CancelReasons)
	}
	checkoutID, err := model.IDFromHex(abandoned.CheckoutID)
	if err != nil {
		t.Fatalf("parse checkout id: %v", err)
	}
	var reservation model.StockReservation
	if err := server.database.Collection("stock_reservations").FindOne(
		t.Context(), bson.M{"checkout_id": checkoutID},
	).Decode(&reservation); err != nil {
		t.Fatalf("find stock reservation: %v", err)
	}
	if reservation.Status != model.StockReservationReleased || reservation.Reason != "customer_cancelled" {
		t.Fatalf("reservation should be released by the customer: %+v", reservation)
	}
	released, err := server.database.Collection("inventory_movements").CountDocuments(
		t.Context(),
		bson.M{"checkout_id": checkoutID, "type": model.InventoryMovementReleased, "reason": "customer_cancelled"},
	)
	if err != nil || released != 1 {
		t.Fatalf("cancel should write one released movement: count=%d err=%v", released, err)
	}

	// A cancelled order cannot be paid; cancelling it again succeeds.
	requireError(t,
		server.request(t, http.MethodPost, orderPath(abandoned.OrderIDs[0], "payment"), customer.Token, "", nil),
		http.StatusConflict, "order_not_pending")
	requireSuccess(t,
		server.request(t, http.MethodPost, orderPath(abandoned.OrderIDs[0], "cancel"), customer.Token, "", nil),
		http.StatusOK)
	confirmCancelled := server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "", map[string]any{
		"reference": abandoned.Payment.Reference,
	})
	requireError(t, confirmCancelled, http.StatusConflict, "conflict")

	// Paying again completes the order, which can then no longer be cancelled.
	paid := checkoutUnpaid("integration-unpaid-order-0002")
	retry = server.request(t, http.MethodPost, orderPath(paid.OrderIDs[0], "payment"), customer.Token, "", nil)
	requireSuccess(t, retry, http.StatusOK)
	decodeJSON(t, retry.Data, &retried)
	requireSuccess(t,
		server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "", map[string]any{
			"reference": retried.Payment.Reference,
		}),
		http.StatusOK)
	requireError(t,
		server.request(t, http.MethodPost, orderPath(paid.OrderIDs[0], "cancel"), customer.Token, "", nil),
		http.StatusConflict, "order_not_pending")
	if stock := productStock(); stock != 8 {
		t.Fatalf("a paid order keeps its units, stock=%d", stock)
	}
}

// integrationClientTuning runs the suite with the production client options
// (compression, idle and connecting limits, client-wide operation timeout), so
// transactions and cursors are exercised under them.
var integrationClientTuning = db.WithClientTuning(db.ClientTuning{
	Compressors: []string{"snappy"}, MaxConnIdle: 5 * time.Minute,
	MaxConnecting: 4, OperationTimeout: 30 * time.Second,
})
