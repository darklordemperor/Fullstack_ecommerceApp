package repository

import (
	"context"
	"fmt"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.CouponWalletRepository = (*CouponWalletRepository)(nil)

// CouponWalletRepository keeps the vouchers customers saved.
type CouponWalletRepository struct {
	db    *mongo.Database
	saved *mongo.Collection
}

func NewCouponWalletRepository(db *mongo.Database) *CouponWalletRepository {
	return &CouponWalletRepository{db: db, saved: db.Collection("coupon_wallet")}
}

func (r *CouponWalletRepository) CountOthers(ctx context.Context, userID, couponID model.ID) (int64, error) {
	return r.saved.CountDocuments(ctx, bson.M{"user_id": userID, "coupon_id": bson.M{"$ne": couponID}})
}

func (r *CouponWalletRepository) Save(
	ctx context.Context, userID model.ID, coupon *model.Coupon, at time.Time,
) error {
	_, err := r.saved.UpdateOne(ctx,
		bson.M{"user_id": userID, "coupon_id": coupon.ID},
		bson.M{"$setOnInsert": bson.M{
			"_id": model.NewID(), "code": coupon.Code, "created_at": at.UTC(),
			"expires_at": coupon.EndsAt.UTC().Add(model.CouponWalletRetention),
		}},
		options.UpdateOne().SetUpsert(true),
	)
	if mongo.IsDuplicateKeyError(err) {
		return nil // Saved by a second tap at the same moment.
	}
	return err
}

func (r *CouponWalletRepository) Remove(ctx context.Context, userID, couponID model.ID) error {
	_, err := r.saved.DeleteOne(ctx, bson.M{"user_id": userID, "coupon_id": couponID})
	return err
}

func (r *CouponWalletRepository) List(
	ctx context.Context, userID model.ID, endedAfter time.Time,
) ([]model.WalletCoupon, error) {
	type entry struct {
		CouponID model.ID `bson:"coupon_id"`
		Count    int64    `bson:"reserved_count"`
		Used     int64    `bson:"used_count"`
	}
	byUser := bson.M{"user_id": userID}
	var saved, rewards, uses []entry
	if err := findAllOldestFirst(ctx, r.saved, byUser, &saved); err != nil {
		return nil, err
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("seller_follow_rewards"), byUser, &rewards); err != nil {
		return nil, err
	}
	reward := make(map[model.ID]bool, len(rewards))
	ids := make([]model.ID, 0, len(saved)+len(rewards))
	for _, item := range saved {
		ids = append(ids, item.CouponID)
	}
	for _, item := range rewards {
		reward[item.CouponID] = true
		ids = append(ids, item.CouponID)
	}
	if len(ids) == 0 {
		return []model.WalletCoupon{}, nil
	}
	var coupons []model.Coupon
	if err := findAllOldestFirst(ctx, r.db.Collection("coupons"), bson.M{
		"_id": bson.M{"$in": ids}, "ends_at": bson.M{"$gt": endedAfter.UTC()},
	}, &coupons); err != nil {
		return nil, err
	}
	if err := findAllOldestFirst(ctx, r.db.Collection("coupon_user_counters"), bson.M{
		"user_id": userID, "coupon_id": bson.M{"$in": ids},
	}, &uses); err != nil {
		return nil, err
	}
	used := make(map[model.ID]int64, len(uses))
	for _, item := range uses {
		used[item.CouponID] = item.Count + item.Used
	}
	shops, err := r.shopNames(ctx, coupons)
	if err != nil {
		return nil, err
	}
	wallet := make([]model.WalletCoupon, len(coupons))
	for i, coupon := range coupons {
		wallet[i] = model.WalletCoupon{Coupon: coupon, Reward: reward[coupon.ID], Uses: used[coupon.ID]}
		if coupon.OwnerID != nil {
			wallet[i].ShopName = shops[*coupon.OwnerID]
		}
	}
	return wallet, nil
}

func (r *CouponWalletRepository) shopNames(
	ctx context.Context, coupons []model.Coupon,
) (map[model.ID]string, error) {
	owners := make([]model.ID, 0, len(coupons))
	for _, coupon := range coupons {
		if coupon.OwnerID != nil {
			owners = append(owners, *coupon.OwnerID)
		}
	}
	cursor, err := r.db.Collection("users").Find(ctx, bson.M{"_id": bson.M{"$in": owners}},
		options.Find().SetProjection(bson.M{"shop_name": 1}))
	if err != nil {
		return nil, fmt.Errorf("read shop names: %w", err)
	}
	var shops []struct {
		ID   model.ID `bson:"_id"`
		Name string   `bson:"shop_name"`
	}
	if err := cursor.All(ctx, &shops); err != nil {
		return nil, fmt.Errorf("decode shop names: %w", err)
	}
	names := make(map[model.ID]string, len(shops))
	for _, shop := range shops {
		names[shop.ID] = shop.Name
	}
	return names, nil
}
