//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

const testStaffEmail = "helper@example.com"

// TestShopStaffWorkWithinWhatTheOwnerAllows follows one helper from the
// invitation to the day they leave.
func TestShopStaffWorkWithinWhatTheOwnerAllows(t *testing.T) {
	server := newIntegrationServer(t)
	owner := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	helperID := registerCustomer(t, server, testStaffEmail).ID
	helper := login(t, server, testStaffEmail, testPassword)
	call := func(method, path, token string, body any) apiResponse {
		t.Helper()
		return server.request(t, method, "/api/v1"+path, token, "", body)
	}
	work := func() model.ShopWork {
		t.Helper()
		response := call(http.MethodGet, "/users/me/shop-staff", helper.Token, nil)
		requireSuccess(t, response, http.StatusOK)
		var work model.ShopWork
		decodeJSON(t, response.Data, &work)
		return work
	}
	verify := func(verified bool) {
		t.Helper()
		if _, err := server.database.Collection("users").UpdateOne(t.Context(),
			bson.M{"_id": helperID}, bson.M{"$set": bson.M{"email_verified": verified}}); err != nil {
			t.Fatal(err)
		}
	}
	_, order := createPaidOrder(t, server, owner, customer, "Staffed Lamp")
	started := call(http.MethodPost, "/conversations", customer.Token,
		map[string]any{"seller_id": order.SellerID.Hex(), "body": "Is it bright?"})
	requireSuccess(t, started, http.StatusCreated)
	var chat struct {
		Conversation model.Conversation `json:"conversation"`
	}
	decodeJSON(t, started.Data, &chat)
	messages := "/conversations/" + chat.Conversation.ID.Hex() + "/messages"

	// Refused invitations.
	invite := func(token, email string, permissions ...string) apiResponse {
		t.Helper()
		return call(http.MethodPost, "/seller/staff", token, model.ShopStaffInvite{Email: email, Permissions: permissions})
	}
	requireError(t, invite(customer.Token, testStaffEmail, "orders"), http.StatusForbidden, "forbidden")
	requireError(t, invite(owner.Token, testStaffEmail), http.StatusBadRequest, "invalid_staff")
	requireError(t, invite(owner.Token, testStaffEmail, "payouts"), http.StatusBadRequest, "invalid_staff")
	requireError(t, invite(owner.Token, testSellerEmail, "orders"), http.StatusBadRequest, "invalid_staff")
	requireError(t, invite(owner.Token, "Helper <"+testStaffEmail+">", "orders"), http.StatusBadRequest, "invalid_staff")

	invited := invite(owner.Token, " Helper@Example.com ", "orders", "orders")
	requireSuccess(t, invited, http.StatusCreated)
	var staff model.ShopStaff
	decodeJSON(t, invited.Data, &staff)
	if staff.Email != testStaffEmail || staff.Status != model.StaffInvited || len(staff.Permissions) != 1 {
		t.Fatalf("invited = %+v", staff)
	}
	requireError(t, invite(owner.Token, testStaffEmail, "orders"), http.StatusConflict, "staff_exists")

	// Having the address is not enough, it must be confirmed.
	accept, member := "/users/me/shop-staff/"+staff.ID.Hex()+"/accept", "/seller/staff/"+staff.ID.Hex()
	if got := work(); got.Membership != nil || len(got.Invitations) != 0 {
		t.Fatalf("unconfirmed address sees %+v", got)
	}
	requireError(t, call(http.MethodPost, accept, helper.Token, nil), http.StatusForbidden, "email_not_verified")
	verify(true)
	if got := work(); len(got.Invitations) != 1 {
		t.Fatalf("work after confirming = %+v", got)
	}
	requireError(t, call(http.MethodGet, "/seller/orders", helper.Token, nil), http.StatusForbidden, "forbidden")
	requireError(t, call(http.MethodPost, accept, owner.Token, nil), http.StatusConflict, "staff_not_allowed")
	requireSuccess(t, call(http.MethodPost, accept, helper.Token, nil), http.StatusOK)
	if got := work(); got.Membership == nil || !got.Membership.May(model.StaffOrders) || len(got.Invitations) != 0 {
		t.Fatalf("work after accepting = %+v", got)
	}

	// Orders are allowed, nothing else is.
	listed := call(http.MethodGet, "/seller/orders", helper.Token, nil)
	requireSuccess(t, listed, http.StatusOK)
	var orders []model.Order
	decodeJSON(t, listed.Data, &orders)
	if len(orders) != 1 || orders[0].ID != order.ID {
		t.Fatalf("the shop's orders = %+v", orders)
	}
	requireSuccess(t, call(http.MethodPut, "/seller/orders/"+order.ID.Hex()+"/fulfillment", helper.Token,
		map[string]any{"status": "processing"}), http.StatusOK)
	for _, path := range []string{
		"/seller/products", "/seller/conversations", "/seller/payouts/summary", "/seller/payout-account",
		"/seller/stats", "/seller/analytics", "/seller/coupons", "/seller/staff", "/seller/staff-activity", "/seller/profile",
	} {
		requireError(t, call(http.MethodGet, path, helper.Token, nil), http.StatusForbidden, "staff_permission_required")
	}
	requireError(t, call(http.MethodPost, "/products", helper.Token, validProduct("Sneaky", 1)),
		http.StatusForbidden, "staff_permission_required")
	requireError(t, call(http.MethodGet, messages, helper.Token, nil), http.StatusForbidden, "staff_permission_required")
	requireError(t, invite(helper.Token, "friend@example.com", "orders"), http.StatusForbidden, "staff_permission_required")

	// The owner allows more, and it counts at once.
	requireError(t, call(http.MethodPut, member, owner.Token, map[string]any{"permissions": []string{}}),
		http.StatusBadRequest, "invalid_staff")
	requireSuccess(t, call(http.MethodPut, member, owner.Token,
		map[string]any{"permissions": []string{"customers", "products"}}), http.StatusOK)
	requireError(t, call(http.MethodGet, "/seller/orders", helper.Token, nil), http.StatusForbidden, "staff_permission_required")
	product := createProduct(t, server, helper.Token, validProduct("Lamp by the helper", 90))
	if product.SellerID != order.SellerID {
		t.Fatalf("product belongs to %s, want the shop %s", product.SellerID, order.SellerID)
	}
	requireSuccess(t, call(http.MethodPost, messages, helper.Token, map[string]any{"body": "Very bright"}), http.StatusCreated)
	var page struct {
		Items []model.ChatMessage `json:"items"`
	}
	read := call(http.MethodGet, messages, customer.Token, nil)
	requireSuccess(t, read, http.StatusOK)
	decodeJSON(t, read.Data, &page)
	if len(page.Items) != 2 || page.Items[1].SenderSide != model.ChatSideSeller {
		t.Fatalf("the customer reads %+v", page.Items)
	}
	// A file that is only checked is not logged.
	requireSuccess(t, call(http.MethodPost, "/seller/products/import", helper.Token, model.ProductImportRequest{
		CSV: "name,description,category,price,stock\nDesk,Oak,Food,100,1\n", DryRun: true,
	}), http.StatusOK)

	logged := call(http.MethodGet, "/seller/staff-activity", owner.Token, nil)
	requireSuccess(t, logged, http.StatusOK)
	var activity []model.ShopStaffActivity
	decodeJSON(t, logged.Data, &activity)
	if len(activity) != 3 || activity[0].Action != "message_sent" || activity[1].Action != "product_created" ||
		activity[2].Action != "order_updated" || activity[2].TargetID != order.ID.Hex() || activity[0].Name != "Other Customer" {
		t.Fatalf("activity = %+v", activity)
	}

	exported := call(http.MethodGet, "/users/me/export", helper.Token, nil)
	requireSuccess(t, exported, http.StatusOK)
	var export model.PersonalDataExport
	decodeJSON(t, exported.Data, &export)
	if len(export.ShopStaff) != 1 || len(export.ShopStaffActivity) != 3 {
		t.Fatalf("export: %+v %+v", export.ShopStaff, export.ShopStaffActivity)
	}

	// Deleting the account ends the work and takes the name out of the log.
	requireSuccess(t, call(http.MethodDelete, "/users/me", helper.Token, map[string]any{"password": testPassword}), http.StatusOK)
	remaining := call(http.MethodGet, "/seller/staff", owner.Token, nil)
	requireSuccess(t, remaining, http.StatusOK)
	logged = call(http.MethodGet, "/seller/staff-activity", owner.Token, nil)
	decodeJSON(t, logged.Data, &activity)
	if string(remaining.Data) != "[]" || activity[0].Name != "Deleted user" {
		t.Fatalf("after deletion: staff %s, activity %+v", remaining.Data, activity[0])
	}
}

// TestRemovedShopStaffLoseAccessAtOnce also covers a shop that may no longer sell.
func TestRemovedShopStaffLoseAccessAtOnce(t *testing.T) {
	server := newIntegrationServer(t)
	owner := login(t, server, testSellerEmail, testPassword)
	helperID := registerCustomer(t, server, testStaffEmail).ID
	helper := login(t, server, testStaffEmail, testPassword)
	users, staffs := server.database.Collection("users"), server.database.Collection("shop_staff")
	var shop struct {
		ID model.ID `bson:"_id"`
	}
	if err := users.FindOne(t.Context(), bson.M{"email": testSellerEmail}).Decode(&shop); err != nil {
		t.Fatal(err)
	}
	hire := func() string {
		t.Helper()
		id := model.NewID()
		if _, err := staffs.InsertOne(t.Context(), bson.M{
			"_id": id, "shop_id": shop.ID, "user_id": helperID, "email": testStaffEmail, "name": "Helper",
			"permissions": bson.A{model.StaffOrders}, "status": model.StaffActive, "created_at": time.Now(),
		}); err != nil {
			t.Fatal(err)
		}
		return id.Hex()
	}
	orders := func() apiResponse {
		t.Helper()
		return server.request(t, http.MethodGet, "/api/v1/seller/orders", helper.Token, "", nil)
	}
	id := hire()
	requireSuccess(t, orders(), http.StatusOK)
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/seller/staff/"+id, owner.Token, "", nil), http.StatusOK)
	requireError(t, orders(), http.StatusForbidden, "forbidden")
	requireError(t, server.request(t, http.MethodDelete, "/api/v1/seller/staff/"+id, owner.Token, "", nil), http.StatusNotFound, "not_found")

	id = hire()
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/users/me/shop-staff/"+id, helper.Token, "", nil), http.StatusOK)
	requireError(t, orders(), http.StatusForbidden, "forbidden")

	hire()
	if _, err := users.UpdateOne(t.Context(), bson.M{"_id": shop.ID}, bson.M{"$set": bson.M{"banned": true}}); err != nil {
		t.Fatal(err)
	}
	requireError(t, orders(), http.StatusForbidden, "forbidden")
}
