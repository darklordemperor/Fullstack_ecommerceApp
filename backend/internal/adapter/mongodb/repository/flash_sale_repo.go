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

var _ domain.FlashSaleRepository = (*FlashSaleRepository)(nil)

// FlashSaleRepository keeps sales in flash_sales (remaining units are
// decremented in place), per-checkout claims in flash_sale_claims and each
// customer's claimed units per sale in flash_sale_customers.
type FlashSaleRepository struct {
	sales     *mongo.Collection
	claims    *mongo.Collection
	customers *mongo.Collection
}

func NewFlashSaleRepository(db *mongo.Database) *FlashSaleRepository {
	return &FlashSaleRepository{
		sales:     db.Collection("flash_sales"),
		claims:    db.Collection("flash_sale_claims"),
		customers: db.Collection("flash_sale_customers"),
	}
}

var newestSalesFirst = bson.D{{Key: "starts_at", Value: -1}, {Key: "_id", Value: -1}}

// runningFilter matches sales whose window contains now and that are not
// cancelled. A missing cancelled_at matches nil.
func runningFilter(now time.Time) bson.M {
	return bson.M{
		"cancelled_at": nil,
		"starts_at":    bson.M{"$lte": now},
		"ends_at":      bson.M{"$gt": now},
	}
}

func (r *FlashSaleRepository) Create(ctx context.Context, sale *model.FlashSale) error {
	sale.ID = model.NewID()
	_, err := r.sales.InsertOne(ctx, sale)
	return err
}

func (r *FlashSaleRepository) FindByID(ctx context.Context, id model.ID) (*model.FlashSale, error) {
	var sale model.FlashSale
	err := r.sales.FindOne(ctx, bson.M{"_id": id}).Decode(&sale)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &sale, nil
}

func (r *FlashSaleRepository) HasOverlap(
	ctx context.Context,
	productID model.ID,
	startsAt, endsAt time.Time,
) (bool, error) {
	count, err := r.sales.CountDocuments(ctx, bson.M{
		"product_id":   productID,
		"cancelled_at": nil,
		"starts_at":    bson.M{"$lt": endsAt},
		"ends_at":      bson.M{"$gt": startsAt},
	}, options.Count().SetLimit(1))
	return count > 0, err
}

func (r *FlashSaleRepository) ActiveForProducts(
	ctx context.Context,
	productIDs []model.ID,
	now time.Time,
) (map[model.ID]model.FlashSale, error) {
	active := map[model.ID]model.FlashSale{}
	if len(productIDs) == 0 {
		return active, nil
	}
	filter := runningFilter(now)
	filter["product_id"] = bson.M{"$in": productIDs}
	filter["remaining_units"] = bson.M{"$gt": 0}
	cursor, err := r.sales.Find(ctx, filter)
	if err != nil {
		return nil, err
	}
	var sales []model.FlashSale
	if err := cursor.All(ctx, &sales); err != nil {
		return nil, err
	}
	for _, sale := range sales {
		active[sale.ProductID] = sale
	}
	return active, nil
}

func (r *FlashSaleRepository) PageActive(
	ctx context.Context,
	now time.Time,
	page model.PageRequest,
) ([]model.FlashSale, model.PageMeta, error) {
	filter := runningFilter(now)
	filter["remaining_units"] = bson.M{"$gt": 0}
	endingFirst := bson.D{{Key: "ends_at", Value: 1}, {Key: "_id", Value: 1}}
	return findPage[model.FlashSale](ctx, r.sales, filter, endingFirst, page)
}

func (r *FlashSaleRepository) PageBySeller(
	ctx context.Context,
	sellerID model.ID,
	page model.PageRequest,
) ([]model.FlashSale, model.PageMeta, error) {
	return findPage[model.FlashSale](ctx, r.sales, bson.M{"seller_id": sellerID}, newestSalesFirst, page)
}

func (r *FlashSaleRepository) PageAdmin(
	ctx context.Context,
	status string,
	now time.Time,
	page model.PageRequest,
) ([]model.FlashSale, model.PageMeta, error) {
	filter := bson.M{}
	switch status {
	case model.FlashSaleStatusScheduled:
		filter = bson.M{"cancelled_at": nil, "starts_at": bson.M{"$gt": now}}
	case model.FlashSaleStatusActive:
		filter = runningFilter(now)
	case model.FlashSaleStatusEnded:
		filter = bson.M{"cancelled_at": nil, "ends_at": bson.M{"$lte": now}}
	case model.FlashSaleStatusCancelled:
		filter = bson.M{"cancelled_at": bson.M{"$ne": nil}}
	}
	return findPage[model.FlashSale](ctx, r.sales, filter, newestSalesFirst, page)
}

func (r *FlashSaleRepository) Cancel(ctx context.Context, id, sellerID model.ID, now time.Time) (bool, error) {
	filter := bson.M{"_id": id, "cancelled_at": nil, "ends_at": bson.M{"$gt": now}}
	if !sellerID.IsZero() {
		filter["seller_id"] = sellerID
	}
	result, err := r.sales.UpdateOne(ctx, filter, bson.M{"$set": bson.M{"cancelled_at": now, "updated_at": now}})
	if err != nil {
		return false, err
	}
	return result.ModifiedCount == 1, nil
}

// Claim takes the units from the sale, then from the customer's allowance.
// It runs inside the checkout transaction, so a refused allowance also
// rolls back the sale's units; the explicit restore keeps the counts right
// if it is ever called outside one.
func (r *FlashSaleRepository) Claim(
	ctx context.Context,
	claim model.FlashSaleClaim,
	perCustomerLimit int,
	now time.Time,
) (bool, error) {
	if claim.Quantity < 1 || claim.Quantity > perCustomerLimit {
		return false, nil
	}
	saleFilter := runningFilter(now)
	saleFilter["_id"] = claim.SaleID
	saleFilter["remaining_units"] = bson.M{"$gte": claim.Quantity}
	taken, err := r.sales.UpdateOne(ctx, saleFilter, bson.M{
		"$inc": bson.M{"remaining_units": -claim.Quantity},
		"$set": bson.M{"updated_at": now},
	})
	if err != nil {
		return false, fmt.Errorf("claim flash sale units: %w", err)
	}
	if taken.ModifiedCount == 0 {
		return false, nil
	}

	// The counter is created first and then conditionally incremented:
	// MongoDB refuses an upsert whose filter compares the stored count.
	customer := bson.M{"sale_id": claim.SaleID, "user_id": claim.UserID}
	if _, err := r.customers.UpdateOne(ctx, customer,
		bson.M{"$setOnInsert": bson.M{"units": 0, "created_at": now}},
		options.UpdateOne().SetUpsert(true),
	); err != nil {
		return false, fmt.Errorf("create flash sale allowance: %w", err)
	}
	allowance := bson.M{
		"sale_id": claim.SaleID, "user_id": claim.UserID,
		"units": bson.M{"$lte": perCustomerLimit - claim.Quantity},
	}
	counted, err := r.customers.UpdateOne(ctx, allowance, bson.M{
		"$inc": bson.M{"units": claim.Quantity},
		"$set": bson.M{"updated_at": now},
	})
	if err != nil {
		return false, fmt.Errorf("count flash sale allowance: %w", err)
	}
	if counted.ModifiedCount == 0 {
		if _, err := r.sales.UpdateOne(ctx, bson.M{"_id": claim.SaleID},
			bson.M{"$inc": bson.M{"remaining_units": claim.Quantity}}); err != nil {
			return false, fmt.Errorf("restore flash sale units: %w", err)
		}
		return false, nil
	}

	claim.ID = model.NewID()
	claim.Status = model.FlashSaleClaimStatusReserved
	claim.CreatedAt, claim.UpdatedAt = now, now
	if _, err := r.claims.InsertOne(ctx, claim); err != nil {
		return false, fmt.Errorf("record flash sale claim: %w", err)
	}
	return true, nil
}

func (r *FlashSaleRepository) RedeemCheckout(ctx context.Context, checkoutID model.ID) error {
	_, err := r.claims.UpdateMany(ctx,
		bson.M{"checkout_id": checkoutID, "status": model.FlashSaleClaimStatusReserved},
		bson.M{"$set": bson.M{"status": model.FlashSaleClaimStatusRedeemed, "updated_at": time.Now().UTC()}},
	)
	return err
}

// ReleaseCheckout returns a cancelled or expired checkout's units to the
// sale and to the customer's allowance. Each claim is released once.
func (r *FlashSaleRepository) ReleaseCheckout(ctx context.Context, checkoutID model.ID) error {
	cursor, err := r.claims.Find(ctx, bson.M{"checkout_id": checkoutID, "status": model.FlashSaleClaimStatusReserved})
	if err != nil {
		return err
	}
	var claims []model.FlashSaleClaim
	if err := cursor.All(ctx, &claims); err != nil {
		return err
	}
	now := time.Now().UTC()
	for _, claim := range claims {
		released, err := r.claims.UpdateOne(ctx,
			bson.M{"_id": claim.ID, "status": model.FlashSaleClaimStatusReserved},
			bson.M{"$set": bson.M{"status": model.FlashSaleClaimStatusReleased, "updated_at": now}},
		)
		if err != nil {
			return fmt.Errorf("release flash sale claim: %w", err)
		}
		if released.ModifiedCount == 0 {
			continue
		}
		if _, err := r.sales.UpdateOne(ctx, bson.M{"_id": claim.SaleID},
			bson.M{"$inc": bson.M{"remaining_units": claim.Quantity}, "$set": bson.M{"updated_at": now}}); err != nil {
			return fmt.Errorf("restore flash sale units: %w", err)
		}
		if _, err := r.customers.UpdateOne(ctx, bson.M{"sale_id": claim.SaleID, "user_id": claim.UserID},
			bson.M{"$inc": bson.M{"units": -claim.Quantity}, "$set": bson.M{"updated_at": now}}); err != nil {
			return fmt.Errorf("restore flash sale allowance: %w", err)
		}
	}
	return nil
}
