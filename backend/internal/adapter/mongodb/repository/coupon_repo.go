package repository

import (
	"context"
	"errors"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.CouponRepository = (*CouponRepository)(nil)

type CouponRepository struct {
	coupons     *mongo.Collection
	redemptions *mongo.Collection
	userCounts  *mongo.Collection
	rewards     *mongo.Collection
}

func NewCouponRepository(db *mongo.Database) *CouponRepository {
	return &CouponRepository{
		coupons: db.Collection("coupons"), redemptions: db.Collection("coupon_redemptions"),
		userCounts: db.Collection("coupon_user_counters"),
		rewards:    db.Collection("seller_follow_rewards"),
	}
}

func (r *CouponRepository) Create(ctx context.Context, coupon *model.Coupon) error {
	now := time.Now().UTC()
	if coupon.ID.IsZero() {
		coupon.ID = model.NewID()
	}
	coupon.CreatedAt = now
	coupon.UpdatedAt = now
	_, err := r.coupons.InsertOne(ctx, coupon)
	if mongo.IsDuplicateKeyError(err) {
		return domain.ErrCouponInvalid
	}
	return err
}

func (r *CouponRepository) List(
	ctx context.Context,
	page, limit int,
) ([]model.Coupon, model.PageMeta, error) {
	return r.list(ctx, bson.M{}, page, limit)
}

func (r *CouponRepository) ListByOwner(
	ctx context.Context,
	ownerType string,
	ownerID model.ID,
	page, limit int,
) ([]model.Coupon, model.PageMeta, error) {
	return r.list(ctx, bson.M{
		"owner_type": ownerType,
		"owner_id":   ownerID,
	}, page, limit)
}

func (r *CouponRepository) list(
	ctx context.Context,
	filter bson.M,
	page, limit int,
) ([]model.Coupon, model.PageMeta, error) {
	if page < 1 {
		page = 1
	}
	if limit < 1 || limit > 100 {
		limit = 20
	}
	total, err := r.coupons.CountDocuments(ctx, filter)
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	cursor, err := r.coupons.Find(
		ctx,
		filter,
		options.Find().
			SetSort(bson.D{{Key: "created_at", Value: -1}}).
			SetSkip(int64((page-1)*limit)).
			SetLimit(int64(limit)),
	)
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	defer cursor.Close(ctx)
	var coupons []model.Coupon
	if err := cursor.All(ctx, &coupons); err != nil {
		return nil, model.PageMeta{}, err
	}
	if coupons == nil {
		coupons = []model.Coupon{}
	}
	totalPages := 0
	if total > 0 {
		totalPages = int((total + int64(limit) - 1) / int64(limit))
	}
	return coupons, model.PageMeta{
		Page: page, Limit: limit, Total: total, TotalPages: totalPages,
		HasNext: page < totalPages, HasPrevious: page > 1,
	}, nil
}

func (r *CouponRepository) FindByCode(ctx context.Context, code string) (*model.Coupon, error) {
	var coupon model.Coupon
	err := r.coupons.FindOne(ctx, bson.M{"code": code}).Decode(&coupon)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &coupon, err
}

func (r *CouponRepository) FindByID(
	ctx context.Context,
	id model.ID,
) (*model.Coupon, error) {
	var coupon model.Coupon
	err := r.coupons.FindOne(ctx, bson.M{"_id": id}).Decode(&coupon)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &coupon, err
}

func (r *CouponRepository) ListPublicBySeller(
	ctx context.Context,
	sellerID model.ID,
	limit int,
) ([]model.ShopVoucher, error) {
	if limit < 1 || limit > 50 {
		limit = 20
	}
	now := time.Now().UTC()
	cursor, err := r.coupons.Find(
		ctx,
		bson.M{
			"owner_type": model.CouponOwnerSeller,
			"owner_id":   sellerID,
			"visibility": model.CouponVisibilityPublic,
			"active":     true,
			"starts_at":  bson.M{"$lte": now},
			"ends_at":    bson.M{"$gt": now},
		},
		options.Find().
			SetSort(bson.D{{Key: "ends_at", Value: 1}, {Key: "_id", Value: 1}}).
			SetLimit(int64(limit)),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var coupons []model.Coupon
	if err := cursor.All(ctx, &coupons); err != nil {
		return nil, err
	}
	vouchers := make([]model.ShopVoucher, 0, len(coupons))
	for _, coupon := range coupons {
		vouchers = append(vouchers, model.PublicShopVoucher(&coupon))
	}
	return vouchers, nil
}

func (r *CouponRepository) FindActiveFollowReward(
	ctx context.Context,
	sellerID model.ID,
) (*model.Coupon, error) {
	now := time.Now().UTC()
	var coupon model.Coupon
	err := r.coupons.FindOne(
		ctx,
		bson.M{
			"owner_type": model.CouponOwnerSeller,
			"owner_id":   sellerID,
			"visibility": model.CouponVisibilityFollowers,
			"active":     true,
			"starts_at":  bson.M{"$lte": now},
			"ends_at":    bson.M{"$gt": now},
		},
		options.FindOne().SetSort(bson.D{{Key: "created_at", Value: -1}}),
	).Decode(&coupon)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &coupon, err
}

func (r *CouponRepository) HasFollowReward(
	ctx context.Context,
	userID, couponID model.ID,
) (bool, error) {
	count, err := r.rewards.CountDocuments(
		ctx,
		bson.M{"user_id": userID, "coupon_id": couponID},
	)
	return count > 0, err
}

func (r *CouponRepository) UpdateStatus(
	ctx context.Context,
	id model.ID,
	ownerID *model.ID,
	status string,
	active bool,
) (*model.Coupon, error) {
	filter := bson.M{"_id": id}
	if ownerID != nil {
		filter["owner_type"] = model.CouponOwnerSeller
		filter["owner_id"] = *ownerID
	}
	var coupon model.Coupon
	err := r.coupons.FindOneAndUpdate(
		ctx,
		filter,
		bson.M{"$set": bson.M{
			"status":     status,
			"active":     active,
			"updated_at": time.Now().UTC(),
		}},
		options.FindOneAndUpdate().SetReturnDocument(options.After),
	).Decode(&coupon)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &coupon, err
}

func (r *CouponRepository) UsageCount(
	ctx context.Context,
	couponID, userID model.ID,
) (int64, error) {
	var counter struct {
		ReservedCount int64 `bson:"reserved_count"`
		UsedCount     int64 `bson:"used_count"`
	}
	err := r.userCounts.FindOne(ctx, bson.M{
		"coupon_id": couponID,
		"user_id":   userID,
	}).Decode(&counter)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return r.redemptions.CountDocuments(ctx, bson.M{
			"coupon_id": couponID,
			"user_id":   userID,
			"$or": bson.A{
				bson.M{"status": bson.M{"$in": bson.A{
					model.CouponUsageReserved,
					model.CouponUsageRedeemed,
				}}},
				bson.M{"status": bson.M{"$exists": false}},
			},
		})
	}
	return counter.ReservedCount + counter.UsedCount, err
}

func (r *CouponRepository) Reserve(
	ctx context.Context,
	coupon *model.Coupon,
	userID model.ID,
	checkoutKey string,
	discountSatang int64,
) error {
	var existing model.CouponRedemption
	err := r.redemptions.FindOne(ctx, bson.M{
		"coupon_id":    coupon.ID,
		"user_id":      userID,
		"checkout_key": checkoutKey,
	}).Decode(&existing)
	if err == nil {
		if existing.Status == model.CouponUsageReserved ||
			existing.Status == model.CouponUsageRedeemed {
			return nil
		}
		if existing.Status == "" {
			return domain.ErrCouponUsed
		}
	}
	if err != nil && !errors.Is(err, mongo.ErrNoDocuments) {
		return err
	}

	perUserLimit := coupon.PerUserLimit
	if perUserLimit <= 0 {
		perUserLimit = 1
	}
	now := time.Now().UTC()
	// MongoDB refuses $expr in an upsert's filter, so the per-user counter is
	// created first and then incremented only while it is under the limit.
	// The conditional increment is one document update, so the limit holds
	// under concurrent checkouts; (coupon_id, user_id) is unique.
	_, err = r.userCounts.UpdateOne(
		ctx,
		bson.M{"coupon_id": coupon.ID, "user_id": userID},
		bson.M{"$setOnInsert": bson.M{
			"_id": model.NewID(), "coupon_id": coupon.ID, "user_id": userID,
			"reserved_count": int64(0), "used_count": int64(0),
			"created_at": now, "updated_at": now,
		}},
		options.UpdateOne().SetUpsert(true),
	)
	if err != nil && !mongo.IsDuplicateKeyError(err) {
		return err
	}
	userResult, err := r.userCounts.UpdateOne(
		ctx,
		bson.M{
			"coupon_id": coupon.ID,
			"user_id":   userID,
			"$expr": bson.M{"$lt": bson.A{
				bson.M{"$add": bson.A{
					bson.M{"$ifNull": bson.A{"$reserved_count", 0}},
					bson.M{"$ifNull": bson.A{"$used_count", 0}},
				}},
				perUserLimit,
			}},
		},
		bson.M{
			"$inc": bson.M{"reserved_count": 1},
			"$set": bson.M{"updated_at": now},
		},
	)
	if err != nil {
		return err
	}
	if userResult.MatchedCount == 0 {
		return domain.ErrCouponUsed
	}

	result, err := r.coupons.UpdateOne(
		ctx,
		bson.M{
			"_id": coupon.ID,
			"$and": bson.A{
				bson.M{"$or": bson.A{
					bson.M{"max_uses": 0},
					bson.M{"$expr": bson.M{"$lt": bson.A{
						bson.M{"$add": bson.A{
							bson.M{"$ifNull": bson.A{"$used_count", 0}},
							bson.M{"$ifNull": bson.A{"$reserved_count", 0}},
						}},
						"$max_uses",
					}}},
				}},
				bson.M{"$or": bson.A{
					bson.M{"budget_satang": 0},
					bson.M{"$expr": bson.M{"$lte": bson.A{
						bson.M{"$add": bson.A{
							bson.M{"$ifNull": bson.A{"$redeemed_budget_satang", 0}},
							bson.M{"$ifNull": bson.A{"$reserved_budget_satang", 0}},
							discountSatang,
						}},
						"$budget_satang",
					}}},
				}},
			},
		},
		bson.M{
			"$inc": bson.M{
				"reserved_count":         1,
				"reserved_budget_satang": discountSatang,
			},
			"$set": bson.M{"updated_at": now},
		},
	)
	if err != nil {
		return err
	}
	if result.MatchedCount != 1 {
		return domain.ErrCouponUsed
	}
	_, err = r.redemptions.InsertOne(ctx, model.CouponRedemption{
		ID: model.NewID(), CouponID: coupon.ID, UserID: userID,
		CheckoutKey: checkoutKey, DiscountSatang: discountSatang,
		Status: model.CouponUsageReserved, ReservedAt: now,
		CreatedAt: now, UpdatedAt: now,
	})
	if mongo.IsDuplicateKeyError(err) {
		return domain.ErrIdempotencyConflict
	}
	return err
}

func (r *CouponRepository) RedeemCheckout(
	ctx context.Context,
	checkoutKey string,
) error {
	return r.transitionCheckout(
		ctx,
		checkoutKey,
		model.CouponUsageRedeemed,
	)
}

func (r *CouponRepository) ReleaseCheckout(
	ctx context.Context,
	checkoutKey string,
) error {
	return r.transitionCheckout(
		ctx,
		checkoutKey,
		model.CouponUsageReleased,
	)
}

func (r *CouponRepository) GiveBack(
	ctx context.Context,
	checkoutKey string,
	couponID, orderID model.ID,
	orders int,
) error {
	// Writing the order down first makes two shops that cancel at once wait
	// for each other, so the last one sees both.
	var used struct {
		ID              model.ID   `bson:"_id"`
		UserID          model.ID   `bson:"user_id"`
		DiscountSatang  int64      `bson:"discount_satang"`
		CancelledOrders []model.ID `bson:"cancelled_orders"`
	}
	err := r.redemptions.FindOneAndUpdate(ctx,
		bson.M{"checkout_key": checkoutKey, "coupon_id": couponID, "status": model.CouponUsageRedeemed},
		bson.M{"$addToSet": bson.M{"cancelled_orders": orderID}},
		options.FindOneAndUpdate().SetReturnDocument(options.After),
	).Decode(&used)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil
	}
	if err != nil || len(used.CancelledOrders) < orders {
		return err
	}
	now := time.Now().UTC()
	if _, err := r.redemptions.UpdateOne(ctx, bson.M{"_id": used.ID}, bson.M{"$set": bson.M{
		"status": model.CouponUsageReleased, "released_at": now, "updated_at": now,
	}}); err != nil {
		return err
	}
	if _, err := r.coupons.UpdateOne(ctx, bson.M{"_id": couponID}, bson.M{
		"$inc": bson.M{"used_count": -1, "redeemed_budget_satang": -used.DiscountSatang},
		"$set": bson.M{"updated_at": now},
	}); err != nil {
		return err
	}
	_, err = r.userCounts.UpdateOne(ctx, bson.M{"coupon_id": couponID, "user_id": used.UserID}, bson.M{
		"$inc": bson.M{"used_count": -1}, "$set": bson.M{"updated_at": now},
	})
	return err
}

func (r *CouponRepository) transitionCheckout(
	ctx context.Context,
	checkoutKey, targetStatus string,
) error {
	cursor, err := r.redemptions.Find(ctx, bson.M{
		"checkout_key": checkoutKey,
		"status":       model.CouponUsageReserved,
	})
	if err != nil {
		return err
	}
	defer cursor.Close(ctx)
	var reservations []model.CouponRedemption
	if err := cursor.All(ctx, &reservations); err != nil {
		return err
	}
	now := time.Now().UTC()
	for _, reservation := range reservations {
		update := bson.M{
			"$set": bson.M{
				"status":     targetStatus,
				"updated_at": now,
			},
		}
		if targetStatus == model.CouponUsageRedeemed {
			update["$set"].(bson.M)["redeemed_at"] = now
		} else {
			update["$set"].(bson.M)["released_at"] = now
		}
		result, err := r.redemptions.UpdateOne(
			ctx,
			bson.M{
				"_id":    reservation.ID,
				"status": model.CouponUsageReserved,
			},
			update,
		)
		if err != nil {
			return err
		}
		if result.ModifiedCount == 0 {
			continue
		}
		couponIncrement := bson.M{
			"reserved_count":         -1,
			"reserved_budget_satang": -reservation.DiscountSatang,
		}
		userIncrement := bson.M{"reserved_count": -1}
		if targetStatus == model.CouponUsageRedeemed {
			couponIncrement["used_count"] = 1
			couponIncrement["redeemed_budget_satang"] = reservation.DiscountSatang
			userIncrement["used_count"] = 1
		}
		if _, err := r.coupons.UpdateOne(
			ctx,
			bson.M{"_id": reservation.CouponID},
			bson.M{
				"$inc": couponIncrement,
				"$set": bson.M{"updated_at": now},
			},
		); err != nil {
			return err
		}
		if _, err := r.userCounts.UpdateOne(
			ctx,
			bson.M{
				"coupon_id": reservation.CouponID,
				"user_id":   reservation.UserID,
			},
			bson.M{
				"$inc": userIncrement,
				"$set": bson.M{"updated_at": now},
			},
		); err != nil {
			return err
		}
	}
	return nil
}
