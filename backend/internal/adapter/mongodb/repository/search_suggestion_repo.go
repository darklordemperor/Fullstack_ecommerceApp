package repository

import (
	"context"
	"regexp"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

// suggestionTimeout gives up on a slow answer: the customer has typed on.
const suggestionTimeout = 2 * time.Second

// SearchSuggestionRepository finds names that contain the typed text. The
// text is matched literally, so it works inside Thai words too.
type SearchSuggestionRepository struct {
	products *mongo.Collection
	profiles *mongo.Collection
}

func NewSearchSuggestionRepository(db *mongo.Database) *SearchSuggestionRepository {
	return &SearchSuggestionRepository{
		products: db.Collection("products"), profiles: db.Collection("seller_profiles"),
	}
}

func (r *SearchSuggestionRepository) Products(ctx context.Context, text string, limit int) ([]model.ProductSuggestion, error) {
	var rows []struct {
		ID    model.ID `bson:"_id"`
		Name  string   `bson:"name"`
		Image string   `bson:"image"`
	}
	err := suggest(ctx, r.products, "name", text, bson.M{"hidden": notHidden}, "sold_count", limit,
		bson.M{"name": 1, "image": bson.M{"$first": "$images"}}, &rows)
	if err != nil {
		return nil, err
	}
	products := make([]model.ProductSuggestion, len(rows))
	for i, row := range rows {
		products[i] = model.ProductSuggestion{ID: row.ID, Name: row.Name, Image: row.Image}
	}
	return products, nil
}

func (r *SearchSuggestionRepository) Shops(ctx context.Context, text string, limit int) ([]model.ShopSuggestion, error) {
	var rows []struct {
		SellerID model.ID `bson:"seller_id"`
		Slug     string   `bson:"slug"`
		ShopName string   `bson:"shop_name"`
		LogoURL  string   `bson:"logo_url"`
	}
	err := suggest(ctx, r.profiles, "shop_name", text,
		bson.M{"status": model.SellerProfileStatusActive}, "follower_count", limit,
		bson.M{"seller_id": 1, "slug": 1, "shop_name": 1, "logo_url": 1}, &rows)
	if err != nil {
		return nil, err
	}
	shops := make([]model.ShopSuggestion, len(rows))
	for i, row := range rows {
		shops[i] = model.ShopSuggestion{SellerID: row.SellerID, Slug: row.Slug, ShopName: row.ShopName, LogoURL: row.LogoURL}
	}
	return shops, nil
}

// suggest reads names containing text: those starting with it first, then the
// most popular.
func suggest(
	ctx context.Context,
	collection *mongo.Collection,
	field, text string,
	filter bson.M,
	popularity string,
	limit int,
	projection bson.M,
	rows any,
) error {
	ctx, cancel := context.WithTimeout(ctx, suggestionTimeout)
	defer cancel()
	literal := regexp.QuoteMeta(text)
	filter[field] = bson.Regex{Pattern: literal, Options: "i"}
	cursor, err := collection.Aggregate(ctx, mongo.Pipeline{
		{{Key: "$match", Value: filter}},
		{{Key: "$addFields", Value: bson.M{"starts": bson.M{"$regexMatch": bson.M{
			"input": "$" + field, "regex": "^" + literal, "options": "i",
		}}}}},
		{{Key: "$sort", Value: bson.D{
			{Key: "starts", Value: -1}, {Key: popularity, Value: -1}, {Key: "_id", Value: 1},
		}}},
		{{Key: "$limit", Value: limit}},
		{{Key: "$project", Value: projection}},
	})
	if err != nil {
		return err
	}
	return cursor.All(ctx, rows)
}
