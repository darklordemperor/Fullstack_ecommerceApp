package usecase

import (
	"context"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// PrivacyUsecase serves a user's own privacy controls: the consents they
// gave (privacy policy and marketing) and an export of their personal data.
type PrivacyUsecase struct {
	users    domain.UserRepository
	consents domain.ConsentRepository
	orders   domain.OrderRepository
	refunds  domain.RefundRepository
	support  domain.SupportRepository
	activity domain.PersonalDataReader
	now      func() time.Time
}

func NewPrivacyUsecase(
	users domain.UserRepository,
	consents domain.ConsentRepository,
	orders domain.OrderRepository,
	refunds domain.RefundRepository,
	support domain.SupportRepository,
	activity domain.PersonalDataReader,
) *PrivacyUsecase {
	return &PrivacyUsecase{
		users: users, consents: consents, orders: orders, refunds: refunds,
		support: support, activity: activity,
		now: func() time.Time { return time.Now().UTC() },
	}
}

// Consents returns the user's consents against the current policy version.
// Accounts created before consents were recorded have none, so they report
// the policy as not accepted until the user accepts it.
func (u *PrivacyUsecase) Consents(ctx context.Context, userID model.ID) (*model.ConsentState, error) {
	user, err := u.users.FindByID(ctx, userID)
	if err != nil {
		return nil, err
	}
	if user == nil {
		return nil, domain.ErrNotFound
	}
	state := model.NewConsentState(user.Consents)
	return &state, nil
}

// UpdateConsents accepts the current privacy policy and/or grants or
// withdraws marketing consent. Accepting any version other than the current
// one is ErrPrivacyPolicyNotAccepted, so a client cannot record acceptance
// of text it did not show.
func (u *PrivacyUsecase) UpdateConsents(
	ctx context.Context,
	userID model.ID,
	req model.UpdateConsentsRequest,
) (*model.ConsentState, error) {
	if req.AcceptPrivacyPolicyVersion == "" && req.Marketing == nil {
		return nil, domain.ErrInvalidConsent
	}
	if req.AcceptPrivacyPolicyVersion != "" && req.AcceptPrivacyPolicyVersion != model.PrivacyPolicyVersion {
		return nil, domain.ErrPrivacyPolicyNotAccepted
	}
	at := u.now()
	if req.AcceptPrivacyPolicyVersion != "" {
		if err := u.consents.SetConsent(ctx, userID, model.Consent{
			Purpose: model.ConsentPrivacyPolicy, Version: model.PrivacyPolicyVersion, Granted: true, UpdatedAt: at,
		}); err != nil {
			return nil, err
		}
	}
	if req.Marketing != nil {
		if err := u.consents.SetConsent(ctx, userID, model.Consent{
			Purpose: model.ConsentMarketing, Version: model.PrivacyPolicyVersion, Granted: *req.Marketing, UpdatedAt: at,
		}); err != nil {
			return nil, err
		}
	}
	return u.Consents(ctx, userID)
}

// Export collects everything stored about the user: profile, address book,
// consents, orders, refund requests, support tickets, reviews, wishlist,
// recently viewed products, followed sellers and notifications.
func (u *PrivacyUsecase) Export(ctx context.Context, userID model.ID) (*model.PersonalDataExport, error) {
	user, err := u.users.FindByID(ctx, userID)
	if err != nil {
		return nil, err
	}
	if user == nil {
		return nil, domain.ErrNotFound
	}
	orders, err := u.orders.FindByCustomer(ctx, userID)
	if err != nil {
		return nil, err
	}
	refunds, err := u.refunds.FindByCustomer(ctx, userID)
	if err != nil {
		return nil, err
	}
	tickets, err := u.support.FindByCustomer(ctx, userID)
	if err != nil {
		return nil, err
	}
	activity, err := u.activity.PersonalActivity(ctx, userID)
	if err != nil {
		return nil, err
	}
	follows := make([]model.ExportedFollow, 0, len(activity.Follows))
	for _, follow := range activity.Follows {
		follows = append(follows, model.ExportedFollow{
			SellerID:             follow.SellerID,
			NotificationsEnabled: follow.NotificationsEnabled,
			CreatedAt:            follow.CreatedAt,
		})
	}
	return &model.PersonalDataExport{
		FormatVersion:       model.DataExportFormatVersion,
		ExportedAt:          u.now(),
		Profile:             user,
		Addresses:           nonNil(user.Addresses),
		Orders:              nonNil(orders),
		RefundRequests:      nonNil(refunds),
		SupportTickets:      nonNil(tickets),
		Reviews:             nonNil(activity.Reviews),
		ReviewVotes:         nonNil(activity.ReviewVotes),
		CartItems:           nonNil(activity.CartItems),
		SavedItems:          nonNil(activity.SavedItems),
		Wishlist:            nonNil(activity.Wishlist),
		WishlistSharedSince: activity.WishlistSharedSince,
		RecentlyViewed:      nonNil(activity.RecentlyViewed),
		FollowedSellers:     follows,
		Notifications:       nonNil(activity.Notifications),
		RestockAlerts:       nonNil(activity.RestockAlerts),
		SavedVouchers:       nonNil(activity.SavedVouchers),
		ProductQuestions:    nonNil(activity.ProductQuestions),
		ContentReports:      nonNil(activity.ContentReports),
		Conversations:       nonNil(activity.Conversations),
		ChatMessages:        nonNil(activity.ChatMessages),
		ReturnRequests:      nonNil(activity.ReturnRequests),
		PushDevices:         nonNil(activity.PushDevices),
		PushPreferences:     activity.PushPreferences,
		PayoutAccount:       activity.PayoutAccount,
		ChatAutoReply:       activity.ChatAutoReply,
		ShopSections:        activity.ShopSections,
		PointLots:           activity.PointLots,
		PointEntries:        activity.PointEntries,
		QuickReplies:        nonNil(activity.QuickReplies),
		ShopNews:            nonNil(activity.ShopNews),
		ShopStaff:           nonNil(activity.ShopStaff),
		ShopStaffActivity:   nonNil(activity.ShopStaffActivity),
		Sessions:            nonNil(activity.Sessions),
		KnownDevices:        nonNil(user.KnownDevices),
	}, nil
}

// nonNil makes empty lists encode as [] rather than null.
func nonNil[T any](items []T) []T {
	if items == nil {
		return []T{}
	}
	return items
}
