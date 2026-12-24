package repository

import (
	"context"
	"slices"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.StockAlertRepository = (*StockAlertRepository)(nil)

// StockAlertRepository keeps sellers' low-stock limits. Besides the limit a
// document holds `low`, the variant ids (or "" for the product itself) the
// seller was told about, and `revision`, which counts the handled changes.
type StockAlertRepository struct {
	alerts *mongo.Collection
}

func NewStockAlertRepository(db *mongo.Database) *StockAlertRepository {
	return &StockAlertRepository{alerts: db.Collection("stock_alerts")}
}

func (r *StockAlertRepository) Set(ctx context.Context, alert *model.StockAlert) error {
	set := func() error {
		_, err := r.alerts.UpdateOne(ctx,
			bson.M{"seller_id": alert.SellerID, "product_id": alert.ProductID},
			bson.M{
				"$set":         bson.M{"threshold": alert.Threshold, "updated_at": alert.UpdatedAt.UTC()},
				"$setOnInsert": bson.M{"_id": model.NewID(), "low": bson.A{}, "revision": int64(0)},
			},
			options.UpdateOne().SetUpsert(true),
		)
		return err
	}
	err := set()
	if mongo.IsDuplicateKeyError(err) {
		// Two first saves at once: the other created it, so this one updates it.
		return set()
	}
	return err
}

func (r *StockAlertRepository) Remove(ctx context.Context, sellerID, productID model.ID) error {
	_, err := r.alerts.DeleteOne(ctx, bson.M{"seller_id": sellerID, "product_id": productID})
	return err
}

func (r *StockAlertRepository) ListBySeller(ctx context.Context, sellerID model.ID) ([]model.StockAlert, error) {
	cursor, err := r.alerts.Find(ctx, bson.M{"seller_id": sellerID},
		options.Find().SetSort(bson.D{{Key: "product_id", Value: 1}}).
			SetProjection(bson.M{"_id": 0, "product_id": 1, "threshold": 1, "updated_at": 1}))
	if err != nil {
		return nil, err
	}
	alerts := []model.StockAlert{}
	return alerts, cursor.All(ctx, &alerts)
}

// Changes compares the lines that are low now with the ones already handled.
// The comparison runs in the query, so alerts without news never crowd out
// the others.
func (r *StockAlertRepository) Changes(ctx context.Context, limit int) ([]model.LowStockChange, error) {
	variants := bson.M{"$ifNull": bson.A{"$product.variants", bson.A{}}}
	cursor, err := r.alerts.Aggregate(ctx, mongo.Pipeline{
		{{Key: "$lookup", Value: bson.M{
			"from": "products", "localField": "product_id", "foreignField": "_id",
			"pipeline": bson.A{bson.M{"$project": bson.M{
				"name": 1, "stock": 1,
				"variants.id": 1, "variants.name": 1, "variants.stock": 1, "variants.active": 1,
			}}},
			"as": "product",
		}}},
		{{Key: "$unwind", Value: "$product"}},
		{{Key: "$set", Value: bson.M{"now": bson.M{"$cond": bson.A{
			bson.M{"$gt": bson.A{bson.M{"$size": variants}, 0}},
			bson.M{"$map": bson.M{
				"input": bson.M{"$filter": bson.M{
					"input": variants, "as": "variant",
					"cond": bson.M{"$and": bson.A{
						"$$variant.active", bson.M{"$lte": bson.A{"$$variant.stock", "$threshold"}},
					}},
				}},
				"as": "variant",
				"in": bson.M{"variant_id": "$$variant.id", "name": "$$variant.name", "stock": "$$variant.stock"},
			}},
			bson.M{"$cond": bson.A{
				bson.M{"$lte": bson.A{"$product.stock", "$threshold"}},
				bson.A{bson.M{"variant_id": "", "name": "", "stock": "$product.stock"}},
				bson.A{},
			}},
		}}}}},
		{{Key: "$match", Value: bson.M{"$expr": bson.M{
			"$not": bson.A{bson.M{"$setEquals": bson.A{"$now.variant_id", "$low"}}},
		}}}},
		{{Key: "$sort", Value: bson.D{{Key: "_id", Value: 1}}}},
		{{Key: "$limit", Value: limit}},
		{{Key: "$project", Value: bson.M{
			"seller_id": 1, "product_id": 1, "revision": 1, "low": 1, "now": 1, "name": "$product.name",
		}}},
	})
	if err != nil {
		return nil, err
	}
	var found []struct {
		ID        model.ID `bson:"_id"`
		SellerID  model.ID `bson:"seller_id"`
		ProductID model.ID `bson:"product_id"`
		Revision  int64    `bson:"revision"`
		Name      string   `bson:"name"`
		Low       []string `bson:"low"`
		Now       []struct {
			VariantID string `bson:"variant_id"`
			Name      string `bson:"name"`
			Stock     int    `bson:"stock"`
		} `bson:"now"`
	}
	if err := cursor.All(ctx, &found); err != nil {
		return nil, err
	}
	changes := make([]model.LowStockChange, 0, len(found))
	for _, row := range found {
		change := model.LowStockChange{
			AlertID: row.ID, SellerID: row.SellerID, ProductID: row.ProductID,
			Revision: row.Revision, ProductName: row.Name,
		}
		for _, line := range row.Now {
			change.Low = append(change.Low, model.LowStockLine(line))
			if !slices.Contains(row.Low, line.VariantID) {
				change.Fresh = append(change.Fresh, model.LowStockLine(line))
			}
		}
		changes = append(changes, change)
	}
	return changes, nil
}

func (r *StockAlertRepository) MarkHandled(ctx context.Context, change model.LowStockChange) error {
	low := make([]string, len(change.Low))
	for i, line := range change.Low {
		low[i] = line.VariantID
	}
	_, err := r.alerts.UpdateOne(ctx,
		bson.M{"_id": change.AlertID, "revision": change.Revision},
		bson.M{"$set": bson.M{"low": low}, "$inc": bson.M{"revision": int64(1)}},
	)
	return err
}
