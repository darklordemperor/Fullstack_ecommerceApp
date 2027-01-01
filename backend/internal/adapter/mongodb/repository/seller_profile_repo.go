package repository

import (
	"context"
	"errors"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.SellerProfileRepository = (*SellerProfileRepository)(nil)

type SellerProfileRepository struct {
	profiles *mongo.Collection
	follows  *mongo.Collection
	rewards  *mongo.Collection
}

func NewSellerProfileRepository(db *mongo.Database) *SellerProfileRepository {
	return &SellerProfileRepository{
		profiles: db.Collection("seller_profiles"),
		follows:  db.Collection("seller_follows"),
		rewards:  db.Collection("seller_follow_rewards"),
	}
}

func (r *SellerProfileRepository) EnsureFromUser(
	ctx context.Context,
	user *model.User,
) (*model.SellerProfile, error) {
	if user == nil || user.ID.IsZero() || user.SellerStatus != "approved" {
		return nil, domain.ErrNotFound
	}
	if err := ensureSellerProfileDocument(ctx, r.profiles, user); err != nil {
		return nil, err
	}
	return r.FindBySellerID(ctx, user.ID)
}

func ensureSellerProfileDocument(
	ctx context.Context,
	profiles *mongo.Collection,
	user *model.User,
) error {
	now := time.Now().UTC()
	joinedAt := user.CreatedAt.UTC()
	if joinedAt.IsZero() {
		joinedAt = now
	}
	shopName := strings.TrimSpace(user.ShopName)
	if shopName == "" {
		shopName = strings.TrimSpace(user.Name + " " + user.Lastname)
	}
	_, err := profiles.UpdateOne(
		ctx,
		bson.M{"seller_id": user.ID},
		bson.M{
			"$set": bson.M{
				"shop_name":  shopName,
				"location":   strings.TrimSpace(user.ShopLocation),
				"verified":   true,
				"updated_at": now,
			},
			"$setOnInsert": bson.M{
				"_id":             model.NewID(),
				"seller_id":       user.ID,
				"slug":            model.SellerSlug(shopName, user.ID),
				"logo_url":        strings.TrimSpace(user.ProfileImage),
				"banner_url":      "",
				"description":     "",
				"shipping_policy": "",
				"return_policy":   "",
				"status":          model.SellerProfileStatusActive,
				"preferred":       false,
				"follower_count":  int64(0),
				"joined_at":       joinedAt,
				"created_at":      now,
			},
		},
		options.UpdateOne().SetUpsert(true),
	)
	return err
}

func (r *SellerProfileRepository) FindBySellerID(
	ctx context.Context,
	sellerID model.ID,
) (*model.SellerProfile, error) {
	return r.findOne(ctx, bson.M{
		"seller_id": sellerID,
		"status":    model.SellerProfileStatusActive,
	})
}

func (r *SellerProfileRepository) FindBySlug(
	ctx context.Context,
	slug string,
) (*model.SellerProfile, error) {
	return r.findOne(ctx, bson.M{
		"slug":   strings.ToLower(strings.TrimSpace(slug)),
		"status": model.SellerProfileStatusActive,
	})
}

func (r *SellerProfileRepository) findOne(
	ctx context.Context,
	filter bson.M,
) (*model.SellerProfile, error) {
	var profile model.SellerProfile
	err := r.profiles.FindOne(ctx, filter).Decode(&profile)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &profile, err
}

func (r *SellerProfileRepository) List(
	ctx context.Context,
	query model.SellerProfileQuery,
) (*model.SellerProfilePage, error) {
	query.Page, query.Limit = sellerPageBounds(query.Page, query.Limit)
	filter, textSearch := catalogSearchFilter(query.Search, "shop_name", "description", "location")
	filter["status"] = model.SellerProfileStatusActive
	total, err := r.profiles.CountDocuments(ctx, filter)
	if err != nil {
		return nil, err
	}
	sort := bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}
	switch query.Sort {
	case "followers":
		sort = bson.D{{Key: "follower_count", Value: -1}, {Key: "_id", Value: -1}}
	case "name":
		sort = bson.D{{Key: "shop_name", Value: 1}, {Key: "_id", Value: 1}}
	case "relevance":
		if textSearch {
			sort = bson.D{{Key: "score", Value: bson.M{"$meta": "textScore"}}, {Key: "_id", Value: -1}}
		}
	}
	cursor, err := r.profiles.Find(
		ctx,
		filter,
		options.Find().
			SetSort(sort).
			SetSkip(int64((query.Page-1)*query.Limit)).
			SetLimit(int64(query.Limit)),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var profiles []model.SellerProfile
	if err := cursor.All(ctx, &profiles); err != nil {
		return nil, err
	}
	if profiles == nil {
		profiles = []model.SellerProfile{}
	}
	return &model.SellerProfilePage{
		Items: profiles,
		Meta:  pageMeta(query.Page, query.Limit, total),
	}, nil
}

func (r *SellerProfileRepository) Update(
	ctx context.Context,
	sellerID model.ID,
	req model.SellerProfileRequest,
) error {
	changes := bson.M{
		"description":              req.Description,
		"logo_url":                 req.LogoURL,
		"banner_url":               req.BannerURL,
		"location":                 req.Location,
		"shipping_policy":          req.ShippingPolicy,
		"return_policy":            req.ReturnPolicy,
		"shipping_fee_satang":      req.ShippingFeeSatang,
		"free_shipping_min_satang": req.FreeShippingMinSatang,
		"updated_at":               time.Now().UTC(),
	}
	if times, changed := req.DeliveryTimes(); changed {
		changes["packing_days"] = times.PackingDays
		changes["delivery_min_days"] = times.MinDays
		changes["delivery_max_days"] = times.MaxDays
	}
	if req.ClosedWeekdays != nil {
		changes["closed_weekdays"] = req.ClosedWeekdays
	}
	if req.ClosedDates != nil {
		changes["closed_dates"] = req.ClosedDates
	}
	result, err := r.profiles.UpdateOne(
		ctx,
		bson.M{
			"seller_id": sellerID,
			"status":    model.SellerProfileStatusActive,
		},
		bson.M{"$set": changes},
	)
	if err != nil {
		return err
	}
	if result.MatchedCount == 0 {
		return domain.ErrNotFound
	}
	return nil
}

// SetHoliday closes the shop until the given day; an empty day opens it.
func (r *SellerProfileRepository) SetHoliday(ctx context.Context, sellerID model.ID, until, message string) error {
	now := time.Now().UTC()
	update := bson.M{"$set": bson.M{"holiday_until": until, "holiday_message": message, "updated_at": now}}
	if until == "" {
		update = bson.M{
			"$unset": bson.M{"holiday_until": "", "holiday_message": ""},
			"$set":   bson.M{"updated_at": now},
		}
	}
	result, err := r.profiles.UpdateOne(ctx, bson.M{"seller_id": sellerID, "status": model.SellerProfileStatusActive}, update)
	if err != nil {
		return err
	}
	if result.MatchedCount == 0 {
		return domain.ErrNotFound
	}
	return nil
}

func (r *SellerProfileRepository) SetNotifications(
	ctx context.Context,
	userID, sellerID model.ID,
	enabled bool,
) (bool, error) {
	result, err := r.follows.UpdateOne(
		ctx,
		bson.M{"user_id": userID, "seller_id": sellerID},
		bson.M{"$set": bson.M{
			"notifications_enabled": enabled,
			"updated_at":            time.Now().UTC(),
		}},
	)
	return result.MatchedCount == 1, err
}

func (r *SellerProfileRepository) AddFollow(
	ctx context.Context,
	userID, sellerID model.ID,
) (bool, error) {
	now := time.Now().UTC()
	_, err := r.follows.InsertOne(ctx, model.SellerFollow{
		ID: model.NewID(), UserID: userID, SellerID: sellerID,
		NotificationsEnabled: true, CreatedAt: now, UpdatedAt: now,
	})
	if mongo.IsDuplicateKeyError(err) {
		return false, nil
	}
	return err == nil, err
}

func (r *SellerProfileRepository) RemoveFollow(
	ctx context.Context,
	userID, sellerID model.ID,
) (bool, error) {
	result, err := r.follows.DeleteOne(ctx, bson.M{
		"user_id": userID, "seller_id": sellerID,
	})
	return result.DeletedCount == 1, err
}

func (r *SellerProfileRepository) FollowStatus(
	ctx context.Context,
	userID, sellerID model.ID,
) (bool, bool, error) {
	var follow model.SellerFollow
	err := r.follows.FindOne(ctx, bson.M{
		"user_id": userID, "seller_id": sellerID,
	}).Decode(&follow)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return false, false, nil
	}
	if err != nil {
		return false, false, err
	}
	return true, follow.NotificationsEnabled, nil
}

func (r *SellerProfileRepository) AdjustFollowerCount(
	ctx context.Context,
	sellerID model.ID,
	delta int64,
) error {
	filter := bson.M{"seller_id": sellerID}
	if delta < 0 {
		filter["follower_count"] = bson.M{"$gte": -delta}
	}
	result, err := r.profiles.UpdateOne(ctx, filter, bson.M{
		"$inc": bson.M{"follower_count": delta},
		"$set": bson.M{"updated_at": time.Now().UTC()},
	})
	if err != nil {
		return err
	}
	if result.MatchedCount == 0 && delta > 0 {
		return domain.ErrNotFound
	}
	return nil
}

func (r *SellerProfileRepository) ListFollowed(
	ctx context.Context,
	userID model.ID,
	page, limit int,
) (*model.FollowedSellerPage, error) {
	page, limit = sellerPageBounds(page, limit)
	filter := bson.M{"user_id": userID}
	total, err := r.follows.CountDocuments(ctx, filter)
	if err != nil {
		return nil, err
	}
	cursor, err := r.follows.Find(
		ctx,
		filter,
		options.Find().
			SetSort(bson.D{{Key: "created_at", Value: -1}}).
			SetSkip(int64((page-1)*limit)).
			SetLimit(int64(limit)),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var follows []model.SellerFollow
	if err := cursor.All(ctx, &follows); err != nil {
		return nil, err
	}
	if len(follows) == 0 {
		return &model.FollowedSellerPage{
			Items: []model.FollowedSeller{},
			Meta:  pageMeta(page, limit, total),
		}, nil
	}
	ids := make([]model.ID, 0, len(follows))
	for _, follow := range follows {
		ids = append(ids, follow.SellerID)
	}
	profileCursor, err := r.profiles.Find(ctx, bson.M{
		"seller_id": bson.M{"$in": ids},
		"status":    model.SellerProfileStatusActive,
	})
	if err != nil {
		return nil, err
	}
	defer profileCursor.Close(ctx)
	var unordered []model.SellerProfile
	if err := profileCursor.All(ctx, &unordered); err != nil {
		return nil, err
	}
	bySellerID := make(map[model.ID]model.SellerProfile, len(unordered))
	for _, profile := range unordered {
		bySellerID[profile.SellerID] = profile
	}
	profiles := make([]model.FollowedSeller, 0, len(unordered))
	for index, sellerID := range ids {
		if profile, ok := bySellerID[sellerID]; ok {
			profiles = append(profiles, model.FollowedSeller{
				SellerProfile:        profile,
				NotificationsEnabled: follows[index].NotificationsEnabled,
			})
		}
	}
	return &model.FollowedSellerPage{
		Items: profiles,
		Meta:  pageMeta(page, limit, total),
	}, nil
}

func (r *SellerProfileRepository) ListFollowerIDs(
	ctx context.Context,
	sellerID, afterID model.ID,
	limit int,
) ([]model.ID, error) {
	if limit < 1 || limit > 1000 {
		limit = 500
	}
	filter := bson.M{
		"seller_id":             sellerID,
		"notifications_enabled": true,
	}
	if !afterID.IsZero() {
		filter["user_id"] = bson.M{"$gt": afterID}
	}
	cursor, err := r.follows.Find(
		ctx,
		filter,
		options.Find().
			SetSort(bson.D{{Key: "user_id", Value: 1}}).
			SetLimit(int64(limit)).
			SetProjection(bson.M{"user_id": 1}),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var follows []model.SellerFollow
	if err := cursor.All(ctx, &follows); err != nil {
		return nil, err
	}
	ids := make([]model.ID, 0, len(follows))
	for _, follow := range follows {
		ids = append(ids, follow.UserID)
	}
	return ids, nil
}

func (r *SellerProfileRepository) GrantFollowReward(
	ctx context.Context,
	reward model.SellerFollowReward,
) (bool, error) {
	if reward.ID.IsZero() {
		reward.ID = model.NewID()
	}
	reward.CreatedAt = time.Now().UTC()
	_, err := r.rewards.InsertOne(ctx, reward)
	if mongo.IsDuplicateKeyError(err) {
		return false, nil
	}
	return err == nil, err
}

func (r *SellerProfileRepository) FindFollowReward(
	ctx context.Context,
	userID, sellerID model.ID,
) (*model.SellerFollowReward, error) {
	var reward model.SellerFollowReward
	err := r.rewards.FindOne(ctx, bson.M{
		"user_id": userID, "seller_id": sellerID,
	}).Decode(&reward)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &reward, err
}

func sellerPageBounds(page, limit int) (int, int) {
	if page < 1 {
		page = 1
	}
	if limit < 1 || limit > 50 {
		limit = 20
	}
	return page, limit
}

func pageMeta(page, limit int, total int64) model.PageMeta {
	totalPages := 0
	if total > 0 {
		totalPages = int((total + int64(limit) - 1) / int64(limit))
	}
	return model.PageMeta{
		Page: page, Limit: limit, Total: total, TotalPages: totalPages,
		HasNext: page < totalPages, HasPrevious: page > 1,
	}
}

// ShippingRates returns the delivery rates and times of the given shops. Shops
// that set neither are left out and ship free.
func (r *SellerProfileRepository) ShippingRates(
	ctx context.Context,
	sellerIDs []model.ID,
) (map[model.ID]model.ShippingRate, error) {
	rates := map[model.ID]model.ShippingRate{}
	if len(sellerIDs) == 0 {
		return rates, nil
	}
	today := model.BangkokDay(time.Now())
	cursor, err := r.profiles.Find(ctx,
		bson.M{"seller_id": bson.M{"$in": sellerIDs}, "$or": bson.A{
			bson.M{"shipping_fee_satang": bson.M{"$gt": 0}},
			bson.M{"holiday_until": bson.M{"$gt": today}},
			bson.M{"delivery_max_days": bson.M{"$gt": 0}},
		}},
		options.Find().SetProjection(bson.M{
			"seller_id": 1, "shipping_fee_satang": 1, "free_shipping_min_satang": 1, "holiday_until": 1,
			"packing_days": 1, "delivery_min_days": 1, "delivery_max_days": 1,
			"closed_weekdays": 1, "closed_dates": 1,
		}),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	for cursor.Next(ctx) {
		var row struct {
			SellerID              model.ID `bson:"seller_id"`
			ShippingFeeSatang     int64    `bson:"shipping_fee_satang"`
			FreeShippingMinSatang int64    `bson:"free_shipping_min_satang"`
			HolidayUntil          string   `bson:"holiday_until"`
			PackingDays           int      `bson:"packing_days"`
			DeliveryMinDays       int      `bson:"delivery_min_days"`
			DeliveryMaxDays       int      `bson:"delivery_max_days"`
			ClosedWeekdays        []int    `bson:"closed_weekdays"`
			ClosedDates           []string `bson:"closed_dates"`
		}
		if err := cursor.Decode(&row); err != nil {
			return nil, err
		}
		rate := model.ShippingRate{
			FeeSatang: row.ShippingFeeSatang, FreeShippingMinSatang: row.FreeShippingMinSatang,
			Delivery: model.DeliveryTimes{
				PackingDays: row.PackingDays, MinDays: row.DeliveryMinDays, MaxDays: row.DeliveryMaxDays,
			},
			DaysOff: model.ShopDaysOff{Weekdays: row.ClosedWeekdays, Dates: row.ClosedDates},
		}
		if row.HolidayUntil > today {
			rate.HolidayUntil = row.HolidayUntil
		}
		rates[row.SellerID] = rate
	}
	return rates, cursor.Err()
}
