package usecase

import (
	"context"
	"encoding/json"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestRegisterRecordsConsents(t *testing.T) {
	for _, marketing := range []bool{false, true} {
		repo := &fakeUserRepo{}
		uc := newAuthUsecase(repo, newFakeRefreshRepo())
		user, err := uc.Register(context.Background(), model.RegisterRequest{
			Email: "ada@example.com", Password: "abc12345",
			AcceptPrivacyPolicy: true, PrivacyPolicyVersion: model.PrivacyPolicyVersion,
			MarketingOptIn: marketing,
		})
		if err != nil {
			t.Fatalf("register: %v", err)
		}
		state := model.NewConsentState(user.Consents)
		if !state.PrivacyPolicyAccepted || state.Marketing != marketing {
			t.Fatalf("marketing=%v: unexpected consents %+v", marketing, state)
		}
		withdrawn, ok := model.FindConsent(user.Consents, model.ConsentMarketing)
		if !ok || withdrawn.UpdatedAt.IsZero() {
			t.Fatalf("the marketing choice must be recorded with a time even when off: %+v", user.Consents)
		}
	}
}

func TestRegisterRequiresTheCurrentPrivacyPolicy(t *testing.T) {
	for name, req := range map[string]model.RegisterRequest{
		"not accepted":    {PrivacyPolicyVersion: model.PrivacyPolicyVersion},
		"older version":   {AcceptPrivacyPolicy: true, PrivacyPolicyVersion: "2020-01-01"},
		"missing version": {AcceptPrivacyPolicy: true},
	} {
		repo := &fakeUserRepo{}
		uc := newAuthUsecase(repo, newFakeRefreshRepo())
		req.Email, req.Password = "ada@example.com", "abc12345"
		if _, err := uc.Register(context.Background(), req); !errors.Is(err, domain.ErrPrivacyPolicyNotAccepted) {
			t.Fatalf("%s: expected ErrPrivacyPolicyNotAccepted, got %v", name, err)
		}
		if repo.created != nil {
			t.Fatalf("%s: no user may be created", name)
		}
	}
}

func TestUpdateConsents(t *testing.T) {
	yes, no := true, false
	tests := []struct {
		name          string
		start         []model.Consent
		req           model.UpdateConsentsRequest
		wantErr       error
		wantAccepted  bool
		wantMarketing bool
	}{
		{name: "empty request", req: model.UpdateConsentsRequest{}, wantErr: domain.ErrInvalidConsent},
		{
			name:    "older policy version",
			req:     model.UpdateConsentsRequest{AcceptPrivacyPolicyVersion: "2020-01-01"},
			wantErr: domain.ErrPrivacyPolicyNotAccepted,
		},
		{
			name:         "legacy account accepts the policy",
			req:          model.UpdateConsentsRequest{AcceptPrivacyPolicyVersion: model.PrivacyPolicyVersion},
			wantAccepted: true,
		},
		{
			name:          "opt in to marketing",
			start:         model.RegistrationConsents(false, time.Now()),
			req:           model.UpdateConsentsRequest{Marketing: &yes},
			wantAccepted:  true,
			wantMarketing: true,
		},
		{
			name:         "withdraw marketing",
			start:        model.RegistrationConsents(true, time.Now()),
			req:          model.UpdateConsentsRequest{Marketing: &no},
			wantAccepted: true,
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			user := &model.User{ID: model.NewID(), Consents: tt.start}
			consents := &consentStore{user: user}
			uc := NewPrivacyUsecase(&fakeUserRepo{existing: user}, consents, nil, nil, nil, nil)

			state, err := uc.UpdateConsents(context.Background(), user.ID, tt.req)
			if !errors.Is(err, tt.wantErr) {
				t.Fatalf("expected %v, got %v", tt.wantErr, err)
			}
			if tt.wantErr != nil {
				if consents.writes != 0 {
					t.Fatal("a rejected update must not write")
				}
				return
			}
			if state.PrivacyPolicyAccepted != tt.wantAccepted || state.Marketing != tt.wantMarketing {
				t.Fatalf("unexpected state %+v", state)
			}
			if state.PrivacyPolicyVersion != model.PrivacyPolicyVersion {
				t.Fatalf("state must name the current version, got %q", state.PrivacyPolicyVersion)
			}
		})
	}
}

func TestConsentsOfALegacyAccount(t *testing.T) {
	user := &model.User{ID: model.NewID()}
	uc := NewPrivacyUsecase(&fakeUserRepo{existing: user}, &consentStore{user: user}, nil, nil, nil, nil)
	state, err := uc.Consents(context.Background(), user.ID)
	if err != nil {
		t.Fatal(err)
	}
	if state.PrivacyPolicyAccepted || state.Marketing || state.Consents == nil {
		t.Fatalf("a legacy account has accepted nothing (and lists [] not null): %+v", state)
	}
	outdated := []model.Consent{{Purpose: model.ConsentPrivacyPolicy, Version: "2020-01-01", Granted: true}}
	if model.NewConsentState(outdated).PrivacyPolicyAccepted {
		t.Fatal("accepting an older policy version does not accept the current one")
	}
}

func TestExportCollectsPersonalData(t *testing.T) {
	user := &model.User{
		ID: model.NewID(), Email: "ada@example.com", Password: "hash",
		Addresses: []model.Address{{ID: model.NewID(), RecipientName: "Ada", Phone: "0812345678", Line1: "1"}},
		Consents:  model.RegistrationConsents(true, time.Now()),
	}
	sellerID := model.NewID()
	followedAt := time.Date(2026, 11, 1, 0, 0, 0, 0, time.UTC)
	uc := NewPrivacyUsecase(
		&fakeUserRepo{existing: user}, &consentStore{user: user},
		&deletionOrders{orders: []model.Order{{ID: model.NewID(), Status: model.OrderStatusDelivered}}},
		&deletionRefunds{},
		&exportTickets{tickets: []model.SupportTicket{{ID: model.NewID(), Subject: "Late"}}},
		&activityFake{activity: model.PersonalActivity{
			Reviews: []model.Review{{ID: model.NewID(), Rating: 5}},
			Follows: []model.SellerFollow{{
				ID: model.NewID(), UserID: user.ID, SellerID: sellerID,
				NotificationsEnabled: true, CreatedAt: followedAt,
			}},
		}},
	)

	export, err := uc.Export(context.Background(), user.ID)
	if err != nil {
		t.Fatal(err)
	}
	if export.FormatVersion != model.DataExportFormatVersion || export.ExportedAt.IsZero() {
		t.Fatalf("unexpected header: %+v", export)
	}
	if len(export.Addresses) != 1 || len(export.Orders) != 1 || len(export.SupportTickets) != 1 ||
		len(export.Reviews) != 1 || len(export.Profile.Consents) != 2 {
		t.Fatalf("export is missing records: %+v", export)
	}
	if got := export.FollowedSellers; len(got) != 1 || got[0].SellerID != sellerID ||
		!got[0].NotificationsEnabled || !got[0].CreatedAt.Equal(followedAt) {
		t.Fatalf("unexpected follows: %+v", got)
	}

	encoded, err := json.Marshal(export)
	if err != nil {
		t.Fatal(err)
	}
	var decoded map[string]any
	if err := json.Unmarshal(encoded, &decoded); err != nil {
		t.Fatal(err)
	}
	for _, list := range []string{"refund_requests", "wishlist", "recently_viewed", "notifications"} {
		if _, isList := decoded[list].([]any); !isList {
			t.Fatalf("%s must encode as a list, got %v", list, decoded[list])
		}
	}
	profile := decoded["profile"].(map[string]any)
	if _, leaked := profile["password"]; leaked {
		t.Fatal("the export must not contain the password hash")
	}
	if addresses := decoded["addresses"].([]any); addresses[0].(map[string]any)["phone"] != "0812345678" {
		t.Fatalf("addresses must be exported in full: %v", addresses)
	}
}

func TestExportUnknownUser(t *testing.T) {
	uc := NewPrivacyUsecase(&fakeUserRepo{}, &consentStore{}, nil, nil, nil, nil)
	if _, err := uc.Export(context.Background(), model.NewID()); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("expected ErrNotFound, got %v", err)
	}
}

// consentStore applies SetConsent to the user that fakeUserRepo returns.
type consentStore struct {
	user   *model.User
	writes int
}

func (s *consentStore) SetConsent(_ context.Context, _ model.ID, consent model.Consent) error {
	s.writes++
	for i := range s.user.Consents {
		if s.user.Consents[i].Purpose == consent.Purpose {
			s.user.Consents[i] = consent
			return nil
		}
	}
	s.user.Consents = append(s.user.Consents, consent)
	return nil
}

type exportTickets struct {
	domain.SupportRepository
	tickets []model.SupportTicket
}

func (e *exportTickets) FindByCustomer(context.Context, model.ID) ([]model.SupportTicket, error) {
	return e.tickets, nil
}

type activityFake struct{ activity model.PersonalActivity }

func (a *activityFake) PersonalActivity(context.Context, model.ID) (*model.PersonalActivity, error) {
	return &a.activity, nil
}
