package db

import (
	"bytes"
	"encoding/json"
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
		model.RestockAlert{},
		model.ProductQuestion{},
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

// The API contract declares coupon_applications as an array; clients read
// its length. Orders without coupons store no field (omitempty) and admin
// rows may come from such orders, so decoding must not yield JSON null.
func TestOrdersWithoutCouponsDecodeToEmptyCouponApplications(t *testing.T) {
	t.Parallel()

	order := model.Order{
		ID:                 model.ID("5123456789abcdef01234567"),
		CouponApplications: []model.OrderCouponApplication{},
	}
	var decodedOrder model.Order
	decodeDocument(t, encodeDocument(t, order), &decodedOrder)
	assertJSONArrayField(t, decodedOrder, "coupon_applications")

	row := model.AdminOrderRow{ID: model.ID("6123456789abcdef01234567")}
	var decodedRow model.AdminOrderRow
	decodeDocument(t, encodeDocument(t, row), &decodedRow)
	assertJSONArrayField(t, decodedRow, "coupon_applications")
}

func assertJSONArrayField(t *testing.T, value any, key string) {
	t.Helper()

	encoded, err := json.Marshal(value)
	if err != nil {
		t.Fatalf("marshal %T: %v", value, err)
	}
	var fields map[string]json.RawMessage
	if err := json.Unmarshal(encoded, &fields); err != nil {
		t.Fatalf("unmarshal %T: %v", value, err)
	}
	if got := string(fields[key]); got != "[]" {
		t.Fatalf("%T JSON %s = %s, want []", value, key, got)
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

func TestAddressBookAndShippingSnapshotRoundTrip(t *testing.T) {
	t.Parallel()

	now := time.Date(2026, 11, 30, 9, 0, 0, 0, time.UTC)
	complete := model.Address{
		ID: model.NewID(), RecipientName: "Ada", Phone: "0812345678", Line1: "99/1",
		Subdistrict: "Khlong Toei", District: "Khlong Toei", Province: "Bangkok",
		PostalCode: "10110", IsDefault: true, CreatedAt: now, UpdatedAt: now,
	}
	legacy := model.Address{
		ID: model.NewID(), RecipientName: "Ada", Line1: "Bangkok",
		NeedsReview: true, CreatedAt: now, UpdatedAt: now,
	}
	user := model.User{ID: model.NewID(), Email: "ada@example.com", Addresses: []model.Address{complete, legacy}}

	raw := encodeDocument(t, user)
	stored := raw.Lookup("addresses").Array().Index(1).Document()
	if _, err := stored.LookupErr("needs_review"); err == nil {
		t.Fatal("needs_review is derived and must not be persisted")
	}
	var decoded model.User
	decodeDocument(t, raw, &decoded)
	if len(decoded.Addresses) != 2 || decoded.Addresses[0].NeedsReview || !decoded.Addresses[1].NeedsReview {
		t.Fatalf("needs_review should be derived on read: %+v", decoded.Addresses)
	}
	if decoded.Addresses[0] != complete {
		t.Fatalf("address round trip = %#v, want %#v", decoded.Addresses[0], complete)
	}

	snapshot := complete.Snapshot()
	order := model.Order{ID: model.NewID(), ShippingAddress: &snapshot}
	var decodedOrder model.Order
	decodeDocument(t, encodeDocument(t, order), &decodedOrder)
	if decodedOrder.ShippingAddress == nil || *decodedOrder.ShippingAddress != snapshot {
		t.Fatalf("shipping snapshot round trip = %#v, want %#v", decodedOrder.ShippingAddress, snapshot)
	}
}

func TestConsentRoundTrip(t *testing.T) {
	t.Parallel()

	at := time.Date(2026, 11, 30, 9, 0, 0, 0, time.UTC)
	consents := []model.Consent{
		{Purpose: model.ConsentPrivacyPolicy, Version: model.PrivacyPolicyVersion, Granted: true, UpdatedAt: at},
		{Purpose: model.ConsentMarketing, Version: model.PrivacyPolicyVersion, UpdatedAt: at},
	}
	raw := encodeDocument(t, model.User{ID: model.NewID(), Email: "ada@example.com", Consents: consents})
	stored := raw.Lookup("consents").Array().Index(1).Document()
	if got := stored.Lookup("purpose").StringValue(); got != model.ConsentMarketing {
		t.Fatalf("stored purpose = %q", got)
	}
	if granted, ok := stored.Lookup("granted").BooleanOK(); !ok || granted {
		t.Fatalf("a withdrawn consent must store granted=false, got %v (%v)", granted, ok)
	}
	var decoded model.User
	decodeDocument(t, raw, &decoded)
	if len(decoded.Consents) != 2 || decoded.Consents[0] != consents[0] || decoded.Consents[1] != consents[1] {
		t.Fatalf("consent round trip = %#v, want %#v", decoded.Consents, consents)
	}
}
