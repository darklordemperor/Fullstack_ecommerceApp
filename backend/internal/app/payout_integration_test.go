//go:build integration

package app_test

import (
	"fmt"
	"net/http"
	"sync"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
)

func TestSellerPayoutsFromDeliveryToRefund(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.PlatformCommissionBPS = 500
		cfg.PayoutHoldDays = 0
		cfg.RefundReconcileInterval = 200 * time.Millisecond
	})
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)

	first := deliveredOrder(t, server, seller, customer, "payout-1", 1000)
	summary := payoutSummary(t, server, seller.Token)
	// 1,000.00 baht of items, 5% commission, no shipping fee.
	if summary.AvailableSatang != 95000 || summary.PendingSatang != 0 || summary.CommissionBPS != 500 {
		t.Fatalf("summary after one delivery = %+v", summary)
	}
	ledger := server.request(t, http.MethodGet, "/api/v1/seller/payouts/ledger", seller.Token, "", nil)
	requireSuccess(t, ledger, http.StatusOK)
	var entries []model.SellerLedgerEntry
	decodeJSON(t, ledger.Data, &entries)
	if len(entries) != 1 || entries[0].Kind != model.LedgerKindSale || entries[0].ItemsSatang != 100000 ||
		entries[0].CommissionSatang != 5000 || entries[0].NetSatang != 95000 || entries[0].OrderID != first {
		t.Fatalf("ledger = %+v", entries)
	}

	pay := func(amount int64, reference string) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/admin/payouts", admin.Token, "", map[string]any{
			"seller_id": seller.User.ID.Hex(), "amount_satang": amount, "reference": reference,
		})
	}
	requireError(t, pay(95000, "BANK-001"), http.StatusConflict, "payout_account_missing")

	// The seller adds an account; it reads back masked.
	requireError(t, server.request(t, http.MethodPut, "/api/v1/seller/payout-account", seller.Token, "",
		map[string]any{"bank_name": "K", "account_name": "Demo Shop", "account_number": "12-34"}),
		http.StatusBadRequest, "invalid_payout_account")
	saved := server.request(t, http.MethodPut, "/api/v1/seller/payout-account", seller.Token, "",
		map[string]any{"bank_name": "Kasikornbank", "account_name": "Demo Seller Shop", "account_number": "123-4-56789-0"})
	requireSuccess(t, saved, http.StatusOK)
	var masked model.MaskedPayoutAccount
	decodeJSON(t, saved.Data, &masked)
	if masked.AccountNumberMasked != "••••7890" || masked.BankName != "Kasikornbank" {
		t.Fatalf("masked account = %+v", masked)
	}
	// It is the seller's own data: their export carries it in full.
	exported := server.request(t, http.MethodGet, "/api/v1/users/me/export", seller.Token, "", nil)
	requireSuccess(t, exported, http.StatusOK)
	var export model.PersonalDataExport
	decodeJSON(t, exported.Data, &export)
	if export.PayoutAccount == nil || export.PayoutAccount.AccountNumber != "1234567890" {
		t.Fatalf("seller export payout account = %+v", export.PayoutAccount)
	}

	// Admins see the balance and the full account; the read is audited.
	balances := server.request(t, http.MethodGet, "/api/v1/admin/payouts/balances", admin.Token, "", nil)
	requireSuccess(t, balances, http.StatusOK)
	var owed []model.SellerPayoutBalance
	decodeJSON(t, balances.Data, &owed)
	if len(owed) != 1 || owed[0].SellerID != seller.User.ID || owed[0].AvailableSatang != 95000 || !owed[0].HasPayoutAccount {
		t.Fatalf("admin balances = %+v", owed)
	}
	full := server.request(t, http.MethodGet, "/api/v1/admin/sellers/"+seller.User.ID.Hex()+"/payout-account", admin.Token, "", nil)
	requireSuccess(t, full, http.StatusOK)
	var account model.PayoutAccount
	decodeJSON(t, full.Data, &account)
	if account.AccountNumber != "1234567890" {
		t.Fatalf("admin account = %+v", account)
	}
	requireError(t, server.request(t, http.MethodGet, "/api/v1/seller/payout-account", customer.Token, "", nil),
		http.StatusForbidden, "forbidden")

	requireError(t, pay(95001, "BANK-002"), http.StatusConflict, "payout_exceeds_balance")
	requireError(t, pay(1000, "x"), http.StatusBadRequest, "invalid_payout")
	requireSuccess(t, pay(95000, "BANK-003"), http.StatusCreated)
	if summary := payoutSummary(t, server, seller.Token); summary.AvailableSatang != 0 || summary.PaidOutSatang != 95000 {
		t.Fatalf("summary after payout = %+v", summary)
	}

	// Two admins paying the same balance at once: exactly one succeeds.
	deliveredOrder(t, server, seller, customer, "payout-2", 1000)
	statuses := make([]int, 2)
	var wait sync.WaitGroup
	for i := range statuses {
		wait.Add(1)
		go func(i int) {
			defer wait.Done()
			response, err := server.concurrentRequest(t.Context(), http.MethodPost, "/api/v1/admin/payouts",
				admin.Token, "", map[string]any{
					"seller_id": seller.User.ID.Hex(), "amount_satang": 95000, "reference": fmt.Sprintf("RACE-%d", i),
				})
			if err != nil {
				t.Errorf("concurrent payout: %v", err)
				return
			}
			statuses[i] = response.status
		}(i)
	}
	wait.Wait()
	oneCreatedOneConflict := (statuses[0] == 201 && statuses[1] == 409) || (statuses[0] == 409 && statuses[1] == 201)
	if !oneCreatedOneConflict {
		t.Fatalf("concurrent payouts answered %v, want one 201 and one 409", statuses)
	}

	// Refunding an order that was already paid out leaves a negative balance.
	refund := server.request(t, http.MethodPost, "/api/v1/orders/"+first.Hex()+"/refund-requests", customer.Token, "",
		map[string]any{"reason": "The lamp arrived with a cracked shade and does not switch on."})
	requireSuccess(t, refund, http.StatusCreated)
	var refundRequest model.RefundRequest
	decodeJSON(t, refund.Data, &refundRequest)
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/admin/refund-requests/"+refundRequest.ID.Hex(),
		admin.Token, "", map[string]any{"status": model.RefundStatusApprovedPendingProvider, "resolution": "Damaged"}),
		http.StatusOK)
	stop := runWorkers(t, server)
	defer stop()
	deadline := time.Now().Add(10 * time.Second)
	for {
		summary := payoutSummary(t, server, seller.Token)
		if summary.AvailableSatang == -95000 {
			break
		}
		if time.Now().After(deadline) {
			t.Fatalf("refund reversal never landed: %+v", summary)
		}
		time.Sleep(100 * time.Millisecond)
	}

	audit := server.request(t, http.MethodGet, "/api/v1/admin/audit-logs", admin.Token, "", nil)
	requireSuccess(t, audit, http.StatusOK)
	var logs struct {
		Items []model.AdminAuditLog `json:"items"`
	}
	decodeJSON(t, audit.Data, &logs)
	actions := map[string]int{}
	for _, entry := range logs.Items {
		actions[entry.Action]++
	}
	if actions["payout.recorded"] != 2 || actions["payout_account.viewed"] != 1 {
		t.Fatalf("audit actions = %v", actions)
	}
	history := server.request(t, http.MethodGet, "/api/v1/admin/payouts?seller_id="+seller.User.ID.Hex(), admin.Token, "", nil)
	requireSuccess(t, history, http.StatusOK)
	var payouts []model.SellerPayout
	decodeJSON(t, history.Data, &payouts)
	if len(payouts) != 2 || payouts[0].CreatedByEmail != testAdminEmail {
		t.Fatalf("payout history = %+v", payouts)
	}
}

func TestSellerPayoutsHoldSalesUntilTheHoldEnds(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.PlatformCommissionBPS = 500
		cfg.PayoutHoldDays = 7
	})
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	deliveredOrder(t, server, seller, customer, "payout-hold", 200)
	summary := payoutSummary(t, server, seller.Token)
	if summary.PendingSatang != 19000 || summary.AvailableSatang != 0 || summary.HoldDays != 7 {
		t.Fatalf("a sale inside its hold should be pending: %+v", summary)
	}
	balances := server.request(t, http.MethodGet, "/api/v1/admin/payouts/balances",
		login(t, server, testAdminEmail, testPassword).Token, "", nil)
	requireSuccess(t, balances, http.StatusOK)
	var owed []model.SellerPayoutBalance
	decodeJSON(t, balances.Data, &owed)
	if len(owed) != 0 {
		t.Fatalf("nothing is payable yet: %+v", owed)
	}
}

// deliveredOrder buys one unit of a new product, pays with the mock
// provider and walks the order to delivered.
func deliveredOrder(t *testing.T, server *integrationServer, seller, customer sessionData, key string, price float64) model.ID {
	t.Helper()
	product := createProduct(t, server, seller.Token, validProduct("Payout "+key, price))
	return deliverProduct(t, server, seller, customer, product, key)
}

// deliverProduct has customer buy one product and seller deliver it.
func deliverProduct(t *testing.T, server *integrationServer, seller, customer sessionData, product model.Product, key string) model.ID {
	t.Helper()
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "",
		map[string]any{"product_id": product.ID.Hex(), "quantity": 1}), http.StatusOK)
	response := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token,
		"integration-"+key+"-checkout", map[string]any{})
	requireSuccess(t, response, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, response.Data, &checkout)
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "",
		map[string]any{"reference": checkout.Payment.Reference}), http.StatusOK)
	path := "/api/v1/seller/orders/" + checkout.OrderIDs[0] + "/fulfillment"
	for _, body := range []map[string]any{
		{"status": model.OrderStatusProcessing},
		{"status": model.OrderStatusShipped, "tracking_carrier": "Kerry", "tracking_number": "KER-" + key},
		{"status": model.OrderStatusDelivered},
	} {
		requireSuccess(t, server.request(t, http.MethodPut, path, seller.Token, "", body), http.StatusOK)
	}
	orderID, err := model.IDFromHex(checkout.OrderIDs[0])
	if err != nil {
		t.Fatal(err)
	}
	return orderID
}

func payoutSummary(t *testing.T, server *integrationServer, token string) model.SellerBalance {
	t.Helper()
	response := server.request(t, http.MethodGet, "/api/v1/seller/payouts/summary", token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var summary model.SellerBalance
	decodeJSON(t, response.Data, &summary)
	return summary
}
