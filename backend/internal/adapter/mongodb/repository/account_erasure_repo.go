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

var _ domain.AccountErasureRepository = (*AccountErasureRepository)(nil)

// DeletedUserName replaces the customer's name on records kept after
// deletion (orders for accounting, reviews for other shoppers).
const DeletedUserName = "Deleted user"

// AccountErasureRepository erases one account across collections. Every
// write uses the caller's context, so running it inside
// TransactionManager.WithinTransaction makes the whole erasure atomic.
type AccountErasureRepository struct {
	db *mongo.Database
}

func NewAccountErasureRepository(db *mongo.Database) *AccountErasureRepository {
	return &AccountErasureRepository{db: db}
}

func (r *AccountErasureRepository) EraseAccount(
	ctx context.Context,
	userID model.ID,
	at time.Time,
	unusablePasswordHash string,
) error {
	at = at.UTC()
	users := r.db.Collection("users")
	if err := r.eraseShopWork(ctx, userID); err != nil {
		return err
	}
	result, err := users.UpdateOne(ctx, bson.M{"_id": userID, "deleted_at": bson.M{"$exists": false}}, bson.M{
		"$set": bson.M{
			"name":     "Deleted",
			"lastname": "user",
			// A unique, undeliverable address frees the real one for a new
			// account and keeps the unique email index satisfied.
			"email":               fmt.Sprintf("deleted+%s@deleted.invalid", userID.Hex()),
			"password":            unusablePasswordHash,
			"password_changed_at": at,
			"address":             "",
			"addresses":           bson.A{},
			"consents":            bson.A{},
			"profile_image":       "",
			"gender":              "",
			"age":                 0,
			"email_verified":      false,
			"deleted_at":          at,
			"updated_at":          at,
		},
		"$unset": bson.M{
			"shop_name": "", "shop_location": "", "tax_payer_number": "",
			"seller_status": "", "email_verified_at": "",
			"ended_sessions": "", "known_devices": "",
		},
	})
	if err != nil {
		return fmt.Errorf("anonymize user: %w", err)
	}
	if result.MatchedCount == 0 {
		return domain.ErrNotFound
	}

	byUser := bson.M{"user_id": userID}
	for _, collection := range []string{"refresh_tokens", "account_codes", "carts", "recently_viewed", "notifications", "restock_alerts", "coupon_wallet", "flash_sale_claims", "flash_sale_customers", "push_tokens", "notification_preferences"} {
		if _, err := r.db.Collection(collection).DeleteMany(ctx, byUser); err != nil {
			return fmt.Errorf("delete %s: %w", collection, err)
		}
	}

	// Kept under the account's id; most only for a former administrator or seller.
	for _, collection := range []string{"two_factor", "quick_replies", "chat_auto_replies", "shop_sections", "shop_news_locks", "wishlist_shares"} {
		if _, err := r.db.Collection(collection).DeleteOne(ctx, bson.M{"_id": userID}); err != nil {
			return fmt.Errorf("delete %s: %w", collection, err)
		}
	}

	for collection, filter := range map[string]bson.M{
		"point_accounts": {"_id": userID}, "point_lots": {"user_id": userID},
		"point_spends": {"user_id": userID}, "point_entries": {"user_id": userID},
	} {
		if _, err := r.db.Collection(collection).DeleteMany(ctx, filter); err != nil {
			return fmt.Errorf("delete %s: %w", collection, err)
		}
	}
	if _, err := r.db.Collection("product_bundles").DeleteMany(ctx, bson.M{"seller_id": userID}); err != nil {
		return fmt.Errorf("delete product_bundles: %w", err)
	}
	if _, err := r.db.Collection("shop_news").DeleteMany(ctx, bson.M{"seller_id": userID}); err != nil {
		return fmt.Errorf("delete shop_news: %w", err)
	}

	// Reports the user filed are theirs; reports about their content stay
	// with that content (kept as "Deleted user").
	if _, err := r.db.Collection("content_reports").DeleteMany(ctx, bson.M{"reporter_id": userID}); err != nil {
		return fmt.Errorf("delete content_reports: %w", err)
	}

	// Wishlist entries and follows feed public counters; decrement them for
	// each removed entry so product and storefront figures stay correct.
	productIDs, err := distinctIDs(ctx, r.db.Collection("wishlists"), "product_id", byUser)
	if err != nil {
		return err
	}
	if _, err := r.db.Collection("wishlists").DeleteMany(ctx, byUser); err != nil {
		return fmt.Errorf("delete wishlist: %w", err)
	}
	if len(productIDs) > 0 {
		if _, err := r.db.Collection("products").UpdateMany(ctx,
			bson.M{"_id": bson.M{"$in": productIDs}, "wishlist_count": bson.M{"$gt": 0}},
			bson.M{"$inc": bson.M{"wishlist_count": -1}},
		); err != nil {
			return fmt.Errorf("adjust wishlist counts: %w", err)
		}
	}
	sellerIDs, err := distinctIDs(ctx, r.db.Collection("seller_follows"), "seller_id", byUser)
	if err != nil {
		return err
	}
	if _, err := r.db.Collection("seller_follows").DeleteMany(ctx, byUser); err != nil {
		return fmt.Errorf("delete follows: %w", err)
	}
	if len(sellerIDs) > 0 {
		if _, err := r.db.Collection("seller_profiles").UpdateMany(ctx,
			bson.M{"seller_id": bson.M{"$in": sellerIDs}, "follower_count": bson.M{"$gt": 0}},
			bson.M{"$inc": bson.M{"follower_count": -1}},
		); err != nil {
			return fmt.Errorf("adjust follower counts: %w", err)
		}
	}

	// The same for "helpful" votes and the count on each review.
	reviewIDs, err := distinctIDs(ctx, r.db.Collection("review_votes"), "review_id", byUser)
	if err != nil {
		return err
	}
	if _, err := r.db.Collection("review_votes").DeleteMany(ctx, byUser); err != nil {
		return fmt.Errorf("delete review votes: %w", err)
	}
	if len(reviewIDs) > 0 {
		if _, err := r.db.Collection("reviews").UpdateMany(ctx,
			bson.M{"_id": bson.M{"$in": reviewIDs}, "helpful_count": bson.M{"$gt": 0}},
			bson.M{"$inc": bson.M{"helpful_count": -1}},
		); err != nil {
			return fmt.Errorf("adjust helpful counts: %w", err)
		}
	}

	// Orders stay for accounting and seller records; the delivery location
	// is kept; the customer's name, phone and note to the shop are not.
	byCustomer := bson.M{"customer_id": userID}
	if _, err := r.db.Collection("orders").UpdateMany(ctx, byCustomer, bson.M{
		"$set":   bson.M{"customer_name": DeletedUserName, "updated_at": at},
		"$unset": bson.M{"customer_note": "", "review_reminder": "", "points_due_at": ""},
	}); err != nil {
		return fmt.Errorf("anonymize orders: %w", err)
	}
	if _, err := r.db.Collection("orders").UpdateMany(ctx,
		bson.M{"customer_id": userID, "shipping_address": bson.M{"$type": "object"}},
		bson.M{
			"$set":   bson.M{"shipping_address.recipient_name": DeletedUserName},
			"$unset": bson.M{"shipping_address.phone": ""},
		},
	); err != nil {
		return fmt.Errorf("anonymize shipping snapshots: %w", err)
	}
	// Photos can show the customer or their home, so they go; rating and
	// text stay for other shoppers.
	if _, err := r.db.Collection("reviews").UpdateMany(ctx, byCustomer, bson.M{
		"$set": bson.M{"customer_name": DeletedUserName, "photos": bson.A{}},
	}); err != nil {
		return fmt.Errorf("anonymize reviews: %w", err)
	}
	// Questions stay public for other shoppers, like reviews.
	if _, err := r.db.Collection("product_questions").UpdateMany(ctx, byCustomer, bson.M{
		"$set": bson.M{"customer_name": DeletedUserName},
	}); err != nil {
		return fmt.Errorf("anonymize product questions: %w", err)
	}
	// Chats are private correspondence, so they go entirely, the shop's
	// side included.
	conversationIDs, err := distinctIDs(ctx, r.db.Collection("conversations"), "_id", byCustomer)
	if err != nil {
		return err
	}
	if len(conversationIDs) > 0 {
		if _, err := r.db.Collection("chat_messages").DeleteMany(ctx,
			bson.M{"conversation_id": bson.M{"$in": conversationIDs}}); err != nil {
			return fmt.Errorf("delete chat messages: %w", err)
		}
		if _, err := r.db.Collection("conversations").DeleteMany(ctx, byCustomer); err != nil {
			return fmt.Errorf("delete conversations: %w", err)
		}
	}
	// Open returns block deletion, so only closed ones are left to remove.
	if _, err := r.db.Collection("return_requests").DeleteMany(ctx, byCustomer); err != nil {
		return fmt.Errorf("delete return requests: %w", err)
	}
	if _, err := r.db.Collection("support_tickets").DeleteMany(ctx, byCustomer); err != nil {
		return fmt.Errorf("delete support tickets: %w", err)
	}
	return nil
}

func distinctIDs(ctx context.Context, collection *mongo.Collection, field string, filter bson.M) ([]model.ID, error) {
	var ids []model.ID
	if err := collection.Distinct(ctx, field, filter).Decode(&ids); err != nil {
		return nil, fmt.Errorf("list %s.%s: %w", collection.Name(), field, err)
	}
	return ids, nil
}

func (r *AccountErasureRepository) ReviewPhotoURLs(ctx context.Context, userID model.ID) ([]string, error) {
	cursor, err := r.db.Collection("reviews").Find(ctx,
		bson.M{"customer_id": userID, "photos.0": bson.M{"$exists": true}},
		options.Find().SetProjection(bson.M{"photos": 1}),
	)
	if err != nil {
		return nil, fmt.Errorf("find review photos: %w", err)
	}
	var reviews []model.Review
	if err := cursor.All(ctx, &reviews); err != nil {
		return nil, fmt.Errorf("read review photos: %w", err)
	}
	var urls []string
	for _, review := range reviews {
		for _, photo := range review.Photos {
			urls = append(urls, photo.URL)
		}
	}
	return urls, nil
}

func (r *AccountErasureRepository) PrivatePhotoURLs(ctx context.Context, userID model.ID) ([]string, error) {
	var urls, support []string
	byCustomer := bson.M{"customer_id": userID}
	if err := r.db.Collection("return_requests").Distinct(ctx, "photos.url", byCustomer).Decode(&urls); err != nil {
		return nil, fmt.Errorf("find return photos: %w", err)
	}
	if err := r.db.Collection("support_tickets").Distinct(ctx, "messages.photo.url", byCustomer).Decode(&support); err != nil {
		return nil, fmt.Errorf("find support photos: %w", err)
	}
	urls = append(urls, support...)
	conversationIDs, err := distinctIDs(ctx, r.db.Collection("conversations"), "_id", byCustomer)
	if err != nil || len(conversationIDs) == 0 {
		return urls, err
	}
	var chat []string
	if err := r.db.Collection("chat_messages").Distinct(ctx, "photo.url",
		bson.M{"conversation_id": bson.M{"$in": conversationIDs}}).Decode(&chat); err != nil {
		return nil, fmt.Errorf("find chat photos: %w", err)
	}
	return append(urls, chat...), nil
}

func (r *AccountErasureRepository) ReviewPhotosInUse(ctx context.Context, urls []string) (map[string]bool, error) {
	inUse := map[string]bool{}
	if len(urls) == 0 {
		return inUse, nil
	}
	var used []string
	if err := r.db.Collection("reviews").Distinct(ctx, "photos.url",
		bson.M{"photos.url": bson.M{"$in": urls}},
	).Decode(&used); err != nil {
		return nil, fmt.Errorf("find review photos in use: %w", err)
	}
	for _, url := range used {
		inUse[url] = true
	}
	return inUse, nil
}

// eraseShopWork removes the user from shop staff and deletes invitations to
// their address. The shops keep their log without the name.
func (r *AccountErasureRepository) eraseShopWork(ctx context.Context, userID model.ID) error {
	work, err := shopWorkOf(ctx, r.db, userID)
	if err != nil {
		return err
	}
	if _, err := r.db.Collection("shop_staff").DeleteMany(ctx, work); err != nil {
		return fmt.Errorf("delete shop_staff: %w", err)
	}
	if _, err := r.db.Collection("shop_staff_activity").UpdateMany(ctx, bson.M{"user_id": userID},
		bson.M{"$set": bson.M{"name": DeletedUserName, "user_id": model.ID("")}}); err != nil {
		return fmt.Errorf("anonymize shop_staff_activity: %w", err)
	}
	return nil
}

// shopWorkOf matches the user's work for a shop and the invitations to their
// address, as long as they confirmed that it is theirs.
func shopWorkOf(ctx context.Context, db *mongo.Database, userID model.ID) (bson.M, error) {
	var user struct {
		Email    string `bson:"email"`
		Verified bool   `bson:"email_verified"`
	}
	err := db.Collection("users").FindOne(ctx, bson.M{"_id": userID}).Decode(&user)
	if err != nil && !errors.Is(err, mongo.ErrNoDocuments) {
		return nil, fmt.Errorf("read user email: %w", err)
	}
	if !user.Verified {
		return bson.M{"user_id": userID}, nil
	}
	return bson.M{"$or": bson.A{bson.M{"user_id": userID}, bson.M{"email": user.Email}}}, nil
}
