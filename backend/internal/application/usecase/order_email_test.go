package usecase

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type orderEmailFake struct {
	domain.OrderRepository

	waiting *model.AppNotification
	user    *model.User
	orders  []model.Order
	sendErr error
	sent    []model.EmailMessage
	state   string
	retryAt time.Time
}

func (f *orderEmailFake) ClaimOrderEmail(context.Context, time.Time, time.Time) (*model.AppNotification, error) {
	claimed := f.waiting
	f.waiting = nil
	return claimed, nil
}

func (f *orderEmailFake) FinishOrderEmail(_ context.Context, _ model.ID, state string) error {
	f.state = state
	return nil
}

func (f *orderEmailFake) RetryOrderEmail(_ context.Context, _ model.ID, at time.Time) error {
	f.state, f.retryAt = model.PushStatePending, at
	return nil
}

func (f *orderEmailFake) Send(_ context.Context, message model.EmailMessage) error {
	if f.sendErr != nil {
		return f.sendErr
	}
	f.sent = append(f.sent, message)
	return nil
}

func (f *orderEmailFake) FindByCustomerAndID(_ context.Context, _, id model.ID) (*model.Order, error) {
	for i := range f.orders {
		if f.orders[i].ID == id {
			return &f.orders[i], nil
		}
	}
	return nil, nil
}

type orderEmailUsers struct {
	domain.UserRepository
	fake *orderEmailFake
}

func (r orderEmailUsers) FindByID(context.Context, model.ID) (*model.User, error) {
	return r.fake.user, nil
}

type orderEmailCheckouts struct {
	domain.CheckoutRequestRepository
	fake *orderEmailFake
}

func (r orderEmailCheckouts) FindByID(context.Context, model.ID) (*model.CheckoutRequest, error) {
	checkout := &model.CheckoutRequest{}
	for _, order := range r.fake.orders {
		checkout.OrderIDs = append(checkout.OrderIDs, order.ID)
	}
	return checkout, nil
}

func TestOrderEmails(t *testing.T) {
	now := time.Date(2026, 12, 24, 12, 0, 0, 0, time.UTC)
	order := model.Order{
		ID: model.NewID(), SellerName: "Lamp House", TotalSatang: 129050, Language: model.LanguageThai,
		DeliveryAddress: "99 Secret Road", TrackingCarrier: "Demo Express", TrackingNumber: "DX1",
		Items: []model.CartItem{{Name: "โคมไฟ", VariantName: "L", Quantity: 2}},
	}
	second := model.Order{ID: model.NewID(), SellerName: "Mug Shop", TotalSatang: 100000, Language: model.LanguageThai}
	unknown := order
	unknown.Language = ""
	partial := order
	partial.RefundedSatang, partial.Language = 5000, model.LanguageEnglish
	english := order
	english.Language = model.LanguageEnglish
	verified := &model.User{Email: "c@example.com", EmailVerified: true}
	deleted := now
	on := model.DefaultNotificationPreferences()
	off := on
	off.OrderEmails = false
	status := func(kind, status string) model.AppNotification {
		return model.AppNotification{Type: kind, Data: map[string]string{"order_id": order.ID.Hex(), "status": status}}
	}
	paid := model.AppNotification{Type: model.NotificationTypePayment, Data: map[string]string{"checkout_id": model.NewID().Hex()}}
	shipped := status(model.NotificationTypeShipment, model.OrderStatusShipped)

	tests := []struct {
		name         string
		notification model.AppNotification
		orders       []model.Order
		user         *model.User
		prefs        model.NotificationPreferences
		age          time.Duration
		attempts     int
		sendErr      error
		wantState    string
		wantSubject  string
		wantText     []string
	}{
		{name: "one email for all orders of a payment", notification: paid, orders: []model.Order{order, second},
			wantSubject: "ยืนยันการชำระเงินแล้ว", wantText: []string{"Lamp House", "Mug Shop", "- 2 x โคมไฟ (L)", "ยอดรวม: ฿2,290.50"}},
		{name: "shipped names the parcel", notification: shipped, orders: []model.Order{english},
			wantSubject: "Your order is on its way", wantText: []string{order.ID.Hex(), "Parcel: Demo Express DX1"}},
		{name: "both languages when unknown", notification: status(model.NotificationTypeShipment, model.OrderStatusDelivered),
			orders: []model.Order{unknown}, wantSubject: "Your order was delivered / จัดส่งคำสั่งซื้อของคุณแล้ว",
			wantText: []string{"Your parcel was delivered", "พัสดุของคุณส่งถึงแล้ว"}},
		{name: "partial refund", notification: status(model.NotificationTypeRefund, model.RefundStatusCompleted),
			orders: []model.Order{partial}, wantSubject: "Your refund is complete", wantText: []string{"Refunded: ฿50.00"}},
		{name: "a rejected refund is not mailed", notification: status(model.NotificationTypeRefund, model.RefundStatusRejected),
			orders: []model.Order{order}, wantState: model.PushStateSkipped},
		{name: "turned off", notification: shipped, orders: []model.Order{order}, prefs: off, wantState: model.PushStateSkipped},
		{name: "address not verified", notification: shipped, orders: []model.Order{order},
			user: &model.User{Email: "stranger@example.com"}, wantState: model.PushStateSkipped},
		{name: "account deleted", notification: shipped, orders: []model.Order{order},
			user: &model.User{Email: "x", EmailVerified: true, DeletedAt: &deleted}, wantState: model.PushStateSkipped},
		{name: "too late", notification: shipped, orders: []model.Order{order}, age: 25 * time.Hour, wantState: model.PushStateSkipped},
		{name: "a failure is tried again", notification: shipped, orders: []model.Order{order}, attempts: 2,
			sendErr: errors.New("421"), wantState: model.PushStatePending},
		{name: "until the last attempt", notification: shipped, orders: []model.Order{order}, attempts: orderEmailMaxAttempts,
			sendErr: errors.New("421"), wantState: model.PushStateFailed},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			if test.user == nil {
				test.user = verified
			}
			if test.prefs == (model.NotificationPreferences{}) {
				test.prefs = on
			}
			if test.wantState == "" {
				test.wantState = model.PushStateSent
			}
			test.notification.CreatedAt = now.Add(-test.age)
			test.notification.EmailAttempts = test.attempts
			fake := &orderEmailFake{waiting: &test.notification, user: test.user, orders: test.orders, sendErr: test.sendErr}
			delivery := NewOrderEmailDelivery(fake, orderEmailUsers{fake: fake}, fake, orderEmailCheckouts{fake: fake},
				&pushPreferencesFake{prefs: test.prefs}, fake, unobserved{})
			delivery.now = func() time.Time { return now }
			if handled, err := delivery.DeliverPending(context.Background(), 5); err != nil || handled != 1 {
				t.Fatalf("handled %d, %v", handled, err)
			}
			if fake.state != test.wantState {
				t.Fatalf("state = %q, want %q", fake.state, test.wantState)
			}
			if test.wantState == model.PushStatePending && !fake.retryAt.Equal(now.Add(2*time.Minute)) {
				t.Errorf("retry at %v", fake.retryAt)
			}
			if test.wantState != model.PushStateSent {
				if len(fake.sent) != 0 {
					t.Fatalf("sent %+v", fake.sent)
				}
				return
			}
			message := fake.sent[0]
			if message.To != "c@example.com" || message.Subject != test.wantSubject {
				t.Errorf("email to %q: %q", message.To, message.Subject)
			}
			for _, want := range test.wantText {
				if !strings.Contains(message.Text, want) {
					t.Errorf("text lacks %q:\n%s", want, message.Text)
				}
			}
			if strings.Contains(message.Text, "Secret") {
				t.Error("the email must not carry the address")
			}
		})
	}
}

func TestClientLanguage(t *testing.T) {
	for header, want := range map[string]string{
		"th": "th", "en-US,en;q=0.9": "en", "TH-th;q=1": "th", "fr": "", "": "", "*": "",
	} {
		if got := clientLanguage(WithClientLanguage(context.Background(), header)); got != want {
			t.Errorf("language of %q = %q, want %q", header, got, want)
		}
	}
}
