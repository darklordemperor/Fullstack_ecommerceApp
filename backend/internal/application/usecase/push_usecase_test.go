package usecase

import (
	"context"
	"errors"
	"fmt"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestPushCategories(t *testing.T) {
	for notificationType, want := range map[string]string{
		model.NotificationTypePayment:          model.PushCategoryOrders,
		model.NotificationTypeShipment:         model.PushCategoryOrders,
		model.NotificationTypeRefund:           model.PushCategoryOrders,
		model.NotificationTypeSupport:          model.PushCategoryOrders,
		model.NotificationTypeBackInStock:      model.PushCategoryStockAlerts,
		model.NotificationTypeQuestionAnswered: model.PushCategoryQuestions,
		model.NotificationTypeProductQuestion:  model.PushCategoryQuestions,
		model.NotificationTypeProduct:          model.PushCategoryShops,
		model.NotificationTypeVoucher:          model.PushCategoryShops,
		model.NotificationTypeFollowReward:     model.PushCategoryShops,
		"something_new":                        "",
	} {
		if got := model.PushCategory(notificationType); got != want {
			t.Errorf("PushCategory(%q) = %q, want %q", notificationType, got, want)
		}
	}
	prefs := model.DefaultNotificationPreferences()
	prefs.Shops = false
	if !prefs.Allows(model.NotificationTypeBackInStock) || prefs.Allows(model.NotificationTypeVoucher) ||
		prefs.Allows("something_new") {
		t.Fatal("Allows should follow the categories")
	}
}

func TestRegisterDeviceValidates(t *testing.T) {
	tokens := &pushTokensFake{}
	uc := NewPushSettingsUsecase(tokens, &pushPreferencesFake{})
	user := model.NewID()
	for _, bad := range []model.PushTokenRequest{
		{Token: "", Platform: model.PushPlatformAndroid},
		{Token: "   ", Platform: model.PushPlatformAndroid},
		{Token: "abc", Platform: "windows"},
		{Token: string(make([]byte, model.PushTokenMaxLength+1)), Platform: model.PushPlatformIOS},
		{Token: "abc", Platform: model.PushPlatformAndroid, Kind: "apns"},
	} {
		if err := uc.RegisterDevice(context.Background(), user, bad); !errors.Is(err, domain.ErrInvalidPushToken) {
			t.Errorf("RegisterDevice(%q, %q) err = %v", bad.Token, bad.Platform, err)
		}
	}
	if err := uc.RegisterDevice(context.Background(), user,
		model.PushTokenRequest{Token: "  device-1 ", Platform: model.PushPlatformAndroid}); err != nil {
		t.Fatal(err)
	}
	if got := tokens.byUser[user]; len(got) != 1 || got[0] != "device-1" {
		t.Fatalf("saved tokens = %v", got)
	}
}

func TestDeliverPendingOutcomes(t *testing.T) {
	now := time.Date(2026, 12, 7, 12, 0, 0, 0, time.UTC)
	customer := model.NewID()
	notification := func(notificationType string, attempts int) *model.AppNotification {
		return &model.AppNotification{
			ID: model.NewID(), UserID: customer, Type: notificationType,
			Title: "Back in stock", Body: "Lamp is available again.",
			Data:      map[string]string{"product_id": "p1"},
			CreatedAt: now.Add(-time.Minute), PushAttempts: attempts,
		}
	}
	tests := []struct {
		name         string
		notification *model.AppNotification
		tokens       []string
		prefs        model.NotificationPreferences
		sendErr      map[string]error
		wantState    string
		wantSent     int
		wantTokens   []string
	}{
		{name: "sent to every device", notification: notification(model.NotificationTypeBackInStock, 1),
			tokens: []string{"a", "b"}, prefs: model.DefaultNotificationPreferences(),
			wantState: model.PushStateSent, wantSent: 2, wantTokens: []string{"a", "b"}},
		{name: "category turned off", notification: notification(model.NotificationTypeBackInStock, 1),
			tokens: []string{"a"}, prefs: model.NotificationPreferences{Orders: true},
			wantState: model.PushStateSkipped, wantTokens: []string{"a"}},
		{name: "no devices", notification: notification(model.NotificationTypeShipment, 1),
			prefs: model.DefaultNotificationPreferences(), wantState: model.PushStateSkipped},
		{name: "type never pushed", notification: notification("something_new", 1),
			tokens: []string{"a"}, prefs: model.DefaultNotificationPreferences(),
			wantState: model.PushStateSkipped, wantTokens: []string{"a"}},
		{name: "rejected token is forgotten", notification: notification(model.NotificationTypeShipment, 1),
			tokens: []string{"gone", "ok"}, prefs: model.DefaultNotificationPreferences(),
			sendErr:   map[string]error{"gone": fmt.Errorf("fcm: %w", domain.ErrPushTokenRejected)},
			wantState: model.PushStateSent, wantSent: 1, wantTokens: []string{"ok"}},
		{name: "transient failure retries", notification: notification(model.NotificationTypeShipment, 2),
			tokens: []string{"a"}, prefs: model.DefaultNotificationPreferences(),
			sendErr:   map[string]error{"a": errors.New("503")},
			wantState: model.PushStatePending, wantTokens: []string{"a"}},
		{name: "fails after the last attempt", notification: notification(model.NotificationTypeShipment, pushMaxAttempts),
			tokens: []string{"a"}, prefs: model.DefaultNotificationPreferences(),
			sendErr:   map[string]error{"a": errors.New("503")},
			wantState: model.PushStateFailed, wantTokens: []string{"a"}},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			queue := &pushQueueFake{pending: []*model.AppNotification{test.notification}}
			tokens := &pushTokensFake{byUser: map[model.ID][]string{customer: test.tokens}}
			sender := &pushSenderFake{errs: test.sendErr}
			delivery := NewPushDelivery(queue, tokens, &pushPreferencesFake{prefs: test.prefs}, sender)
			delivery.now = func() time.Time { return now }
			work := &workObserverFake{}
			delivery.WithWorkObserver(work)

			handled, err := delivery.DeliverPending(context.Background(), 10)
			if err != nil || handled != 1 {
				t.Fatalf("handled %d, err %v", handled, err)
			}
			state := queue.finished[test.notification.ID]
			if test.wantState == model.PushStatePending {
				state = model.PushStatePending
				if retry, ok := queue.retried[test.notification.ID]; !ok || !retry.After(now) {
					t.Fatalf("a transient failure should be retried later, got %v", retry)
				}
			}
			if state != test.wantState {
				t.Fatalf("state = %q, want %q", state, test.wantState)
			}
			if work.items != 1 || work.polls == 0 || (work.failed == 1) != (test.wantState == model.PushStateFailed) {
				t.Fatalf("observed %+v for state %q", work, test.wantState)
			}
			if len(sender.sent) != test.wantSent {
				t.Fatalf("sent %d, want %d", len(sender.sent), test.wantSent)
			}
			if fmt.Sprint(tokens.byUser[customer]) != fmt.Sprint(test.wantTokens) {
				t.Fatalf("tokens left = %v, want %v", tokens.byUser[customer], test.wantTokens)
			}
			if test.wantSent > 0 {
				message := sender.sent[0]
				if message.Title != "Back in stock" || message.Data["type"] != test.notification.Type ||
					message.Data["product_id"] != "p1" || message.Data["notification_id"] != test.notification.ID.Hex() {
					t.Fatalf("message = %+v", message)
				}
			}
		})
	}
}

func TestDeliverPendingSkipsStaleNotifications(t *testing.T) {
	now := time.Date(2026, 12, 7, 12, 0, 0, 0, time.UTC)
	customer := model.NewID()
	stale := &model.AppNotification{
		ID: model.NewID(), UserID: customer, Type: model.NotificationTypeShipment,
		CreatedAt: now.Add(-2 * time.Hour), PushAttempts: 1,
	}
	queue := &pushQueueFake{pending: []*model.AppNotification{stale}}
	sender := &pushSenderFake{}
	delivery := NewPushDelivery(queue,
		&pushTokensFake{byUser: map[model.ID][]string{customer: {"a"}}},
		&pushPreferencesFake{prefs: model.DefaultNotificationPreferences()}, sender)
	delivery.now = func() time.Time { return now }
	if _, err := delivery.DeliverPending(context.Background(), 10); err != nil {
		t.Fatal(err)
	}
	if queue.finished[stale.ID] != model.PushStateSkipped || len(sender.sent) != 0 {
		t.Fatalf("a two-hour-old notification should be skipped, got %q and %d sent",
			queue.finished[stale.ID], len(sender.sent))
	}
}

type pushQueueFake struct {
	pending  []*model.AppNotification
	finished map[model.ID]string
	retried  map[model.ID]time.Time
}

func (q *pushQueueFake) ClaimPush(context.Context, time.Time, time.Time) (*model.AppNotification, error) {
	if len(q.pending) == 0 {
		return nil, nil
	}
	next := q.pending[0]
	q.pending = q.pending[1:]
	return next, nil
}

func (q *pushQueueFake) FinishPush(_ context.Context, id model.ID, state string) error {
	if q.finished == nil {
		q.finished = map[model.ID]string{}
	}
	q.finished[id] = state
	return nil
}

func (q *pushQueueFake) RetryPush(_ context.Context, id model.ID, at time.Time) error {
	if q.retried == nil {
		q.retried = map[model.ID]time.Time{}
	}
	q.retried[id] = at
	return nil
}

type pushTokensFake struct {
	byUser map[model.ID][]string
}

func (f *pushTokensFake) Save(_ context.Context, token *model.PushToken) error {
	if f.byUser == nil {
		f.byUser = map[model.ID][]string{}
	}
	f.byUser[token.UserID] = append(f.byUser[token.UserID], token.Token)
	return nil
}

func (f *pushTokensFake) Delete(_ context.Context, userID model.ID, token string) error {
	f.byUser[userID] = without(f.byUser[userID], token)
	return nil
}

func (f *pushTokensFake) DeleteToken(_ context.Context, token string) error {
	for user, tokens := range f.byUser {
		f.byUser[user] = without(tokens, token)
	}
	return nil
}

func (f *pushTokensFake) ListByUser(_ context.Context, userID model.ID) ([]model.PushToken, error) {
	tokens := []model.PushToken{}
	for _, token := range f.byUser[userID] {
		tokens = append(tokens, model.PushToken{UserID: userID, Token: token, Platform: model.PushPlatformAndroid})
	}
	return tokens, nil
}

func without(tokens []string, drop string) []string {
	kept := []string{}
	for _, token := range tokens {
		if token != drop {
			kept = append(kept, token)
		}
	}
	return kept
}

type pushPreferencesFake struct {
	prefs model.NotificationPreferences
}

func (f *pushPreferencesFake) Get(context.Context, model.ID) (model.NotificationPreferences, error) {
	return f.prefs, nil
}

func (f *pushPreferencesFake) Save(_ context.Context, _ model.ID, prefs model.NotificationPreferences) error {
	f.prefs = prefs
	return nil
}

type pushSenderFake struct {
	errs map[string]error
	sent []model.PushMessage
}

func (f *pushSenderFake) Send(_ context.Context, device model.PushToken, message model.PushMessage) error {
	if err := f.errs[device.Token]; err != nil {
		return err
	}
	f.sent = append(f.sent, message)
	return nil
}
