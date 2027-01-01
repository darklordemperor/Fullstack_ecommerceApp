package repository

import (
	"context"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"

	"ecommerce/backend/internal/domain/model"
)

// ExpiryReminderRepository finds points and saved vouchers that expire soon
// and were not named in a reminder yet.
type ExpiryReminderRepository struct {
	lots  *mongo.Collection
	saved *mongo.Collection
}

func NewExpiryReminderRepository(db *mongo.Database) *ExpiryReminderRepository {
	return &ExpiryReminderRepository{lots: db.Collection("point_lots"), saved: db.Collection("coupon_wallet")}
}

func (r *ExpiryReminderRepository) CustomersWithExpiringPoints(
	ctx context.Context, now time.Time, limit int,
) ([]model.ID, error) {
	return distinctCustomers(ctx, r.lots, bson.M{
		"left": bson.M{"$gt": 0}, "reminded": bson.M{"$ne": true},
		"expires_at": bson.M{"$gt": now, "$lte": now.Add(model.PointsReminderLead)},
	}, limit)
}

// MarkPoints takes the customer's points that expire until then off the list.
func (r *ExpiryReminderRepository) MarkPoints(ctx context.Context, userID model.ID, until time.Time) error {
	_, err := r.lots.UpdateMany(ctx,
		bson.M{"user_id": userID, "expires_at": bson.M{"$lte": until}},
		bson.M{"$set": bson.M{"reminded": true}})
	return err
}

// endingVouchers matches saved vouchers about to end. A saved voucher stores
// when it leaves the wallet, which is a fixed time after its end.
func endingVouchers(now time.Time) bson.M {
	return bson.M{
		"reminded": bson.M{"$ne": true},
		"expires_at": bson.M{
			"$gt":  now.Add(model.CouponWalletRetention),
			"$lte": now.Add(model.CouponWalletRetention + model.VoucherReminderLead),
		},
		"created_at": bson.M{"$lte": now.Add(-model.VoucherReminderRest)},
	}
}

func (r *ExpiryReminderRepository) CustomersWithEndingVouchers(
	ctx context.Context, now time.Time, limit int,
) ([]model.ID, error) {
	return distinctCustomers(ctx, r.saved, endingVouchers(now), limit)
}

// EndingVouchers returns the coupons of the customer's saved vouchers that
// are about to end.
func (r *ExpiryReminderRepository) EndingVouchers(
	ctx context.Context, userID model.ID, now time.Time,
) ([]model.ID, error) {
	filter := endingVouchers(now)
	filter["user_id"] = userID
	cursor, err := r.saved.Find(ctx, filter)
	if err != nil {
		return nil, err
	}
	var entries []struct {
		CouponID model.ID `bson:"coupon_id"`
	}
	if err := cursor.All(ctx, &entries); err != nil {
		return nil, err
	}
	ids := make([]model.ID, len(entries))
	for i, entry := range entries {
		ids[i] = entry.CouponID
	}
	return ids, nil
}

func (r *ExpiryReminderRepository) MarkVouchers(ctx context.Context, userID model.ID, couponIDs []model.ID) error {
	_, err := r.saved.UpdateMany(ctx,
		bson.M{"user_id": userID, "coupon_id": bson.M{"$in": couponIDs}},
		bson.M{"$set": bson.M{"reminded": true}})
	return err
}

func distinctCustomers(
	ctx context.Context, collection *mongo.Collection, filter bson.M, limit int,
) ([]model.ID, error) {
	cursor, err := collection.Aggregate(ctx, mongo.Pipeline{
		{{Key: "$match", Value: filter}},
		{{Key: "$group", Value: bson.M{"_id": "$user_id"}}},
		{{Key: "$limit", Value: limit}},
	})
	if err != nil {
		return nil, err
	}
	var customers []struct {
		ID model.ID `bson:"_id"`
	}
	if err := cursor.All(ctx, &customers); err != nil {
		return nil, err
	}
	ids := make([]model.ID, len(customers))
	for i, customer := range customers {
		ids[i] = customer.ID
	}
	return ids, nil
}
