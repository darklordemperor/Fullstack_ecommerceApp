package db

import (
	"bytes"
	"reflect"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestDocumentCodecPreservesUserSchemaAndSecrets(t *testing.T) {
	t.Parallel()

	want := model.User{
		ID:           model.ID("0123456789abcdef01234567"),
		Email:        "buyer@example.com",
		Password:     "hashed-secret",
		ProfileImage: "https://example.com/avatar.png",
		CreatedAt:    time.Date(2026, 11, 5, 1, 2, 3, 0, time.UTC),
		UpdatedAt:    time.Date(2026, 11, 5, 2, 3, 4, 0, time.UTC),
	}
	raw := encodeDocument(t, &want)
	assertObjectID(t, raw, "_id", want.ID)
	assertString(t, raw, "password", want.Password)
	assertString(t, raw, "profile_image", want.ProfileImage)
	if got := raw.Lookup("updated_at"); got.Type != bson.TypeDateTime {
		t.Fatalf("updated_at BSON type = %s, want dateTime", got.Type)
	}
	if value := raw.Lookup("id"); value.Type != 0 {
		t.Fatalf("unexpected legacy-incompatible id field: %v", value.Type)
	}

	var got model.User
	decodeDocument(t, raw, &got)
	if !reflect.DeepEqual(got, want) {
		t.Fatalf("user round trip = %#v, want %#v", got, want)
	}
}

func TestDocumentCodecPreservesPersistenceOnlyFields(t *testing.T) {
	t.Parallel()

	order := model.Order{
		ID:             model.ID("1123456789abcdef01234567"),
		CustomerID:     model.ID("2123456789abcdef01234567"),
		SellerID:       model.ID("3123456789abcdef01234567"),
		IdempotencyKey: "checkout-once",
	}
	orderRaw := encodeDocument(t, order)
	assertString(t, orderRaw, "idempotency_key", order.IdempotencyKey)
	var decodedOrder model.Order
	decodeDocument(t, orderRaw, &decodedOrder)
	if decodedOrder.IdempotencyKey != order.IdempotencyKey {
		t.Fatalf("order idempotency key = %q, want %q", decodedOrder.IdempotencyKey, order.IdempotencyKey)
	}

	token := model.RefreshToken{
		ID:        model.ID("4123456789abcdef01234567"),
		UserID:    model.ID("5123456789abcdef01234567"),
		TokenHash: "sha256-token-hash",
		ExpiresAt: time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC),
		CreatedAt: time.Date(2026, 11, 5, 0, 0, 0, 0, time.UTC),
	}
	tokenRaw := encodeDocument(t, token)
	assertObjectID(t, tokenRaw, "user_id", token.UserID)
	assertString(t, tokenRaw, "token_hash", token.TokenHash)
	var decodedToken model.RefreshToken
	decodeDocument(t, tokenRaw, &decodedToken)
	if !reflect.DeepEqual(decodedToken, token) {
		t.Fatalf("refresh token round trip = %#v, want %#v", decodedToken, token)
	}
}

func TestAllRegisteredDocumentsRoundTrip(t *testing.T) {
	t.Parallel()

	values := []any{
		model.User{},
		model.Product{},
		model.Cart{},
		model.CheckoutRequest{},
		model.StockReservation{},
		model.InventoryMovement{},
		model.PaymentWebhookEvent{},
		model.Order{},
		model.WishlistEntry{},
		model.RecentlyViewedEntry{},
		model.Review{},
		model.Coupon{},
		model.CouponRedemption{},
		model.AppNotification{},
		model.NotificationOutboxEvent{},
		model.SupportMessage{},
		model.SupportTicket{},
		model.RefundRequest{},
		model.RefreshToken{},
		model.SellerProfile{},
		model.SellerFollow{},
		model.SellerFollowReward{},
		model.AdminOrderRow{},
		model.AdminCouponRedemption{},
		model.AdminAuditLog{},
	}
	for _, value := range values {
		value := value
		t.Run(reflect.TypeOf(value).Name(), func(t *testing.T) {
			raw := encodeDocument(t, value)
			target := reflect.New(reflect.TypeOf(value)).Interface()
			decodeDocument(t, raw, target)
		})
	}
}

func encodeDocument(t *testing.T, value any) bson.Raw {
	t.Helper()

	var buffer bytes.Buffer
	encoder := bson.NewEncoder(bson.NewDocumentWriter(&buffer))
	encoder.SetRegistry(mongoRegistry())
	encoder.UseJSONStructTags()
	if err := encoder.Encode(value); err != nil {
		t.Fatalf("encode document: %v", err)
	}
	return bson.Raw(buffer.Bytes())
}

func decodeDocument(t *testing.T, raw bson.Raw, target any) {
	t.Helper()

	decoder := bson.NewDecoder(bson.NewDocumentReader(bytes.NewReader(raw)))
	decoder.SetRegistry(mongoRegistry())
	decoder.UseJSONStructTags()
	if err := decoder.Decode(target); err != nil {
		t.Fatalf("decode document: %v", err)
	}
}

func assertObjectID(t *testing.T, raw bson.Raw, key string, want model.ID) {
	t.Helper()

	value := raw.Lookup(key)
	if value.Type != bson.TypeObjectID {
		t.Fatalf("%s BSON type = %s, want objectID", key, value.Type)
	}
	if got := value.ObjectID().Hex(); got != want.Hex() {
		t.Fatalf("%s = %q, want %q", key, got, want)
	}
}

func assertString(t *testing.T, raw bson.Raw, key, want string) {
	t.Helper()

	value := raw.Lookup(key)
	if value.Type != bson.TypeString {
		t.Fatalf("%s BSON type = %s, want string", key, value.Type)
	}
	if got := value.StringValue(); got != want {
		t.Fatalf("%s = %q, want %q", key, got, want)
	}
}
