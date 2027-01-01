package repository

import (
	"context"
	"errors"
	"fmt"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.PersonalDataReader = (*PersonalDataRepository)(nil)

// PersonalDataRepository reads one user's engagement records for a data
// export. Orders, refunds and tickets come from their own repositories.
type PersonalDataRepository struct {
	db *mongo.Database
}

func NewPersonalDataRepository(db *mongo.Database) *PersonalDataRepository {
	return &PersonalDataRepository{db: db}
}

func (r *PersonalDataRepository) PersonalActivity(ctx context.Context, userID model.ID) (*model.PersonalActivity, error) {
	activity := &model.PersonalActivity{}
	byUser := bson.M{"user_id": userID}
	if err := findAllOldestFirst(ctx, r.db.Collection("reviews"), bson.M{"customer_id": userID}, &activity.Reviews); err != nil {
		return nil, err
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("review_votes"), byUser, &activity.ReviewVotes); err != nil {
		return nil, err
	}
	var cart model.Cart
	if err := r.db.Collection("carts").FindOne(ctx, byUser).Decode(&cart); err != nil && !errors.Is(err, mongo.ErrNoDocuments) {
		return nil, err
	}
	activity.CartItems, activity.SavedItems = cart.Items, cart.SavedItems
	if err := findAllOldestFirst(ctx, r.db.Collection("wishlists"), byUser, &activity.Wishlist); err != nil {
		return nil, err
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("recently_viewed"), byUser, &activity.RecentlyViewed); err != nil {
		return nil, err
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("seller_follows"), byUser, &activity.Follows); err != nil {
		return nil, err
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("notifications"), byUser, &activity.Notifications); err != nil {
		return nil, err
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("restock_alerts"), byUser, &activity.RestockAlerts); err != nil {
		return nil, err
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("coupon_wallet"), byUser, &activity.SavedVouchers); err != nil {
		return nil, err
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("product_questions"), bson.M{"customer_id": userID}, &activity.ProductQuestions); err != nil {
		return nil, err
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("content_reports"), bson.M{"reporter_id": userID}, &activity.ContentReports); err != nil {
		return nil, err
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("conversations"), bson.M{"customer_id": userID}, &activity.Conversations); err != nil {
		return nil, err
	}
	if len(activity.Conversations) > 0 {
		ids := make(bson.A, 0, len(activity.Conversations))
		for _, conversation := range activity.Conversations {
			ids = append(ids, conversation.ID)
		}
		if err := findAllOldestFirst(ctx, r.db.Collection("chat_messages"), bson.M{"conversation_id": bson.M{"$in": ids}}, &activity.ChatMessages); err != nil {
			return nil, err
		}
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("return_requests"), bson.M{"customer_id": userID}, &activity.ReturnRequests); err != nil {
		return nil, err
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("push_tokens"), byUser, &activity.PushDevices); err != nil {
		return nil, err
	}
	prefs, err := NewNotificationPreferenceRepository(r.db).Get(ctx, userID)
	if err != nil {
		return nil, fmt.Errorf("read notification_preferences: %w", err)
	}
	activity.PushPreferences = prefs
	account, err := NewPayoutAccountRepository(r.db).Get(ctx, userID)
	if err != nil {
		return nil, fmt.Errorf("read seller_payout_accounts: %w", err)
	}
	activity.PayoutAccount = account
	if activity.ChatAutoReply, err = NewChatAutoReplyRepository(r.db).Get(ctx, userID); err != nil {
		return nil, fmt.Errorf("read chat_auto_replies: %w", err)
	}
	share, err := NewWishlistShareRepository(r.db).Get(ctx, userID)
	if err != nil {
		return nil, fmt.Errorf("read wishlist_shares: %w", err)
	}
	if share != nil {
		activity.WishlistSharedSince = &share.CreatedAt
	}
	points := NewPointsRepository(r.db)
	if activity.PointLots, err = points.Lots(ctx, userID); err != nil {
		return nil, fmt.Errorf("read point_lots: %w", err)
	}
	if activity.PointEntries, err = points.Entries(ctx, userID, 0); err != nil {
		return nil, fmt.Errorf("read point_entries: %w", err)
	}
	if activity.ShopSections, err = NewShopSectionRepository(r.db).Get(ctx, userID); err != nil {
		return nil, fmt.Errorf("read shop_sections: %w", err)
	}
	if activity.QuickReplies, err = NewQuickReplyRepository(r.db).Get(ctx, userID); err != nil {
		return nil, fmt.Errorf("read quick_replies: %w", err)
	}
	if activity.ShopNews, err = NewShopNewsRepository(r.db).All(ctx, userID); err != nil {
		return nil, fmt.Errorf("read shop_news: %w", err)
	}
	if activity.Sessions, err = NewSessionRepository(r.db).Active(ctx, userID, time.Now().UTC()); err != nil {
		return nil, fmt.Errorf("read sessions: %w", err)
	}
	work, err := shopWorkOf(ctx, r.db, userID)
	if err != nil {
		return nil, err
	}
	if activity.ShopStaff, err = NewShopStaffRepository(r.db).find(ctx, work); err != nil {
		return nil, fmt.Errorf("read shop_staff: %w", err)
	}
	if activity.ShopStaffActivity, err = NewShopStaffRepository(r.db).activityOf(ctx, userID); err != nil {
		return nil, fmt.Errorf("read shop_staff_activity: %w", err)
	}
	return activity, nil
}

func findAllOldestFirst[T any](ctx context.Context, collection *mongo.Collection, filter bson.M, out *[]T) error {
	cursor, err := collection.Find(ctx, filter, options.Find().SetSort(bson.D{{Key: "created_at", Value: 1}, {Key: "_id", Value: 1}}))
	if err != nil {
		return fmt.Errorf("read %s: %w", collection.Name(), err)
	}
	defer cursor.Close(ctx)
	if err := cursor.All(ctx, out); err != nil {
		return fmt.Errorf("decode %s: %w", collection.Name(), err)
	}
	return nil
}
