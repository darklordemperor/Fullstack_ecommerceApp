//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"

	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
)

// TestExpiryRemindersComeOnce moves the end of saved vouchers and points into
// the days in which their customer is reminded of them.
func TestExpiryRemindersComeOnce(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.RestockAlertSweepInterval = 50 * time.Millisecond
	})
	defer runWorkers(t, server)()
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	customerID := customer.User.ID
	now := time.Now().UTC()
	save := func(code string, endsIn time.Duration) model.ID {
		t.Helper()
		created := server.request(t, http.MethodPost, "/api/v1/seller/coupons", seller.Token, "", map[string]any{
			"code": code, "description": code, "discount_type": "percent", "discount_value": 10,
			"status": "active", "visibility": "public", "per_user_limit": 1,
			"starts_at": now.Add(-time.Hour), "ends_at": now.Add(endsIn),
		})
		requireSuccess(t, created, http.StatusCreated)
		var coupon model.Coupon
		decodeJSON(t, created.Data, &coupon)
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/vouchers/"+coupon.ID.Hex(),
			customer.Token, "", nil), http.StatusOK)
		return coupon.ID
	}
	reminders := func(kind string) []model.AppNotification {
		t.Helper()
		cursor, err := server.database.Collection("notifications").Find(t.Context(), bson.M{"type": kind})
		if err != nil {
			t.Fatal(err)
		}
		var sent []model.AppNotification
		if err := cursor.All(t.Context(), &sent); err != nil {
			t.Fatal(err)
		}
		return sent
	}
	waitUntilMarked := func(collection string, want int64) {
		t.Helper()
		for deadline := time.Now().Add(10 * time.Second); ; time.Sleep(50 * time.Millisecond) {
			marked, err := server.database.Collection(collection).CountDocuments(t.Context(), bson.M{"reminded": true})
			if err != nil {
				t.Fatal(err)
			}
			if marked == want {
				return
			}
			if time.Now().After(deadline) {
				t.Fatalf("%d of %s marked, want %d", marked, collection, want)
			}
		}
	}

	// Saved just now: no reminder of what the customer knows. Two days later it is due.
	first, second := save("ENDS1", 20*time.Hour), save("ENDS2", 30*time.Hour)
	save("LATER", 10*24*time.Hour)
	if _, err := server.database.Collection("coupon_wallet").UpdateMany(t.Context(),
		bson.M{"coupon_id": bson.M{"$in": []model.ID{first, second}}},
		bson.M{"$set": bson.M{"created_at": now.Add(-48 * time.Hour)}}); err != nil {
		t.Fatal(err)
	}
	waitUntilMarked("coupon_wallet", 2)
	if sent := reminders(model.NotificationTypeVouchersExpiring); len(sent) != 1 ||
		sent[0].Data["code"] != "ENDS1" || sent[0].Data["more"] != "1" || sent[0].UserID != customerID {
		t.Fatalf("voucher reminders = %+v", sent)
	}

	lot := func(left int, expiresIn time.Duration) {
		t.Helper()
		if _, err := server.database.Collection("point_lots").InsertOne(t.Context(), bson.M{
			"user_id": customerID, "order_id": model.NewID(), "kind": model.PointsEarned, "points": left,
			"left": left, "created_at": now, "expires_at": now.Add(expiresIn),
		}); err != nil {
			t.Fatal(err)
		}
	}
	lot(40, 90*24*time.Hour)
	lot(7, 20*24*time.Hour)
	if sent := reminders(model.NotificationTypePointsExpiring); len(sent) != 0 {
		t.Fatalf("reminded too early: %+v", sent)
	}
	lot(5, 10*24*time.Hour)
	waitUntilMarked("point_lots", 2)
	if sent := reminders(model.NotificationTypePointsExpiring); len(sent) != 1 || sent[0].Data["points"] != "12" {
		t.Fatalf("points reminders = %+v", sent)
	}

	// Off means no notification, and older apps do not switch it on again.
	preferences := map[string]any{"orders": true, "stock_alerts": true, "questions": true, "shops": true, "expiry_reminders": false}
	for range 2 {
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/notification-preferences", customer.Token, "", preferences), http.StatusOK)
		delete(preferences, "expiry_reminders")
	}
	lot(3, 24*time.Hour)
	waitUntilMarked("point_lots", 3)
	if sent := reminders(model.NotificationTypePointsExpiring); len(sent) != 1 {
		t.Fatalf("reminded although switched off: %+v", sent)
	}
}
