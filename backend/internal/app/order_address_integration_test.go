//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestCustomerChangesTheAddressUntilTheShopPacks(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	_, order := createPaidOrder(t, server, seller, customer, "Address lamp")

	created := server.request(t, http.MethodPost, "/api/v1/users/me/addresses", customer.Token, "", map[string]any{
		"label": "Office", "recipient_name": "Malee", "phone": "0812345678", "line1": "99 Office Road",
		"subdistrict": "Silom", "district": "Bang Rak", "province": "Bangkok", "postal_code": "10500",
	})
	requireSuccess(t, created, http.StatusCreated)
	var book []model.Address
	booked := server.request(t, http.MethodGet, "/api/v1/users/me/addresses", customer.Token, "", nil)
	requireSuccess(t, booked, http.StatusOK)
	decodeJSON(t, booked.Data, &book)
	var office model.ID
	for _, address := range book {
		if address.RecipientName == "Malee" {
			office = address.ID
		}
	}

	path := "/api/v1/orders/" + order.ID.Hex() + "/shipping-address"
	change := func(token string, address model.ID) apiResponse {
		return server.request(t, http.MethodPut, path, token, "", map[string]any{"address_id": address.Hex()})
	}
	requireError(t, change(seller.Token, office), http.StatusNotFound, "not_found")
	requireError(t, change(customer.Token, model.NewID()), http.StatusNotFound, "not_found")

	// Sent twice, as after a lost answer: the shop hears of it once.
	for range 2 {
		changed := change(customer.Token, office)
		requireSuccess(t, changed, http.StatusOK)
		var now model.Order
		decodeJSON(t, changed.Data, &now)
		if now.ShippingAddress == nil || now.ShippingAddress.RecipientName != "Malee" || now.TotalSatang != order.TotalSatang {
			t.Fatalf("order after the change: %+v", now.ShippingAddress)
		}
	}
	var notices model.NotificationPage
	inbox := server.request(t, http.MethodGet, "/api/v1/notifications", seller.Token, "", nil)
	requireSuccess(t, inbox, http.StatusOK)
	decodeJSON(t, inbox.Data, &notices)
	told := 0
	for _, notice := range notices.Items {
		if notice.Type == model.NotificationTypeAddressChanged {
			told++
		}
	}
	if told != 1 {
		t.Fatalf("the shop was told %d times, want once", told)
	}

	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/orders/"+order.ID.Hex()+"/fulfillment",
		seller.Token, "", map[string]any{"status": model.OrderStatusProcessing}), http.StatusOK)
	for _, address := range book {
		if address.ID != office {
			requireError(t, change(customer.Token, address.ID), http.StatusConflict, "address_change_closed")
		}
	}
}
