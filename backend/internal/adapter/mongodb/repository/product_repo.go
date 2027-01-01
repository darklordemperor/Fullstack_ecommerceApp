package repository

import (
	"context"
	"errors"
	"maps"
	"strings"
	"sync"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// Compile-time proof the MongoDB implementation satisfies the domain port.
var _ domain.ProductRepository = (*ProductRepository)(nil)

type ProductRepository struct {
	collection  *mongo.Collection
	orders      *mongo.Collection
	salesEvents *mongo.Collection

	// The words of product names and categories, for correcting misspelled
	// searches; rebuilt at most every searchVocabularyTTL.
	vocabularyMu    sync.Mutex
	vocabulary      *searchVocabulary
	vocabularyBuilt time.Time
}

// searchVocabulary is what a search that found nothing is corrected to: how
// often each non-Thai word appears, and the names that contain Thai.
type searchVocabulary struct {
	words map[string]int
	thai  []thaiText
}

const (
	searchVocabularyTTL      = 5 * time.Minute
	searchVocabularyProducts = 5000
)

func NewProductRepository(db *mongo.Database) *ProductRepository {
	return &ProductRepository{
		collection:  db.Collection("products"),
		orders:      db.Collection("orders"),
		salesEvents: db.Collection("product_sales_projection_events"),
	}
}

func (r *ProductRepository) Create(ctx context.Context, product *model.Product) error {
	now := time.Now()
	product.CreatedAt = now
	product.UpdatedAt = now
	_, err := r.collection.InsertOne(ctx, product)
	return err
}

// FindPage lists one page of the catalog. A search sorted by relevance ranks
// products by where the terms appear (see relevanceScore); a first page with
// no results for a misspelled non-Thai word is searched again with the word
// corrected, and CorrectedQuery says so.
func (r *ProductRepository) FindPage(ctx context.Context, query model.ProductQuery) (*model.ProductPage, error) {
	page, err := r.findPage(ctx, query)
	if err != nil || page.Meta.Total > 0 || strings.TrimSpace(query.Search) == "" {
		return page, err
	}
	vocabulary, err := r.loadSearchVocabulary(ctx)
	if err != nil {
		return nil, err
	}
	corrected, changed := correctSearch(searchTermsOf(query.Search), vocabulary.words)
	corrected, thaiChanged := correctThaiSearch(corrected, vocabulary.thai)
	if !changed && !thaiChanged {
		return page, nil
	}
	query.Search = strings.Join(corrected, " ")
	retried, err := r.findPage(ctx, query)
	if err != nil || retried.Meta.Total == 0 {
		return page, err
	}
	retried.CorrectedQuery = query.Search
	return retried, nil
}

func (r *ProductRepository) findPage(ctx context.Context, query model.ProductQuery) (*model.ProductPage, error) {
	filter, textSearch := catalogSearchFilter(query.Search, "name", "description", "category")
	if query.SellerID != nil {
		filter["seller_id"] = *query.SellerID
	}
	if query.Category != "" && query.Category != "All" {
		filter["category"] = query.Category
	}
	price := bson.M{}
	if query.MinRating > 0 {
		filter["rating_average"] = bson.M{"$gte": query.MinRating}
	}
	if query.MinPriceSatang != nil {
		price["$gte"] = *query.MinPriceSatang
	}
	if query.MaxPriceSatang != nil {
		price["$lte"] = *query.MaxPriceSatang
	}
	if len(price) > 0 {
		filter["price_satang"] = price
	}
	if query.Page < 1 {
		query.Page = 1
	}
	if query.Limit < 1 || query.Limit > 50 {
		query.Limit = 20
	}
	total, err := r.countVisible(ctx, filter)
	if err != nil {
		return nil, err
	}
	filter["hidden"] = notHidden
	skip, limit := int64((query.Page-1)*query.Limit), int64(query.Limit)
	var cursor *mongo.Cursor
	if terms := searchTermsOf(query.Search); query.Sort == "relevance" && len(terms) > 0 {
		cursor, err = r.collection.Aggregate(ctx, mongo.Pipeline{
			{{Key: "$match", Value: filter}},
			{{Key: "$addFields", Value: bson.M{"search_score": relevanceScore(terms, textSearch)}}},
			{{Key: "$sort", Value: bson.D{
				{Key: "search_score", Value: -1}, {Key: "sold_count", Value: -1}, {Key: "_id", Value: -1},
			}}},
			{{Key: "$skip", Value: skip}},
			{{Key: "$limit", Value: limit}},
			{{Key: "$project", Value: bson.M{"search_score": 0}}},
		})
	} else {
		cursor, err = r.collection.Find(ctx, filter, options.Find().
			SetSort(productSort(query.Sort, textSearch)).SetSkip(skip).SetLimit(limit))
	}
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var products []model.Product
	if err := cursor.All(ctx, &products); err != nil {
		return nil, err
	}
	if products == nil {
		products = []model.Product{}
	}
	totalPages := 0
	if total > 0 {
		totalPages = int((total + int64(query.Limit) - 1) / int64(query.Limit))
	}
	return &model.ProductPage{
		Items: products,
		Meta: model.PageMeta{
			Page: query.Page, Limit: query.Limit, Total: total, TotalPages: totalPages,
			HasNext: query.Page < totalPages, HasPrevious: query.Page > 1,
		},
	}, nil
}

// notHidden matches products their seller did not hide; most have no field.
var notHidden = bson.M{"$ne": true}

// countVisible takes the few hidden products off the count, so that the count
// itself keeps using the catalog's indexes.
func (r *ProductRepository) countVisible(ctx context.Context, filter bson.M) (int64, error) {
	total, err := countMatching(ctx, r.collection, filter)
	if err != nil || total == 0 {
		return total, err
	}
	onlyHidden := maps.Clone(filter)
	onlyHidden["hidden"] = true
	hidden, err := r.collection.CountDocuments(ctx, onlyHidden)
	return max(total-hidden, 0), err
}

func productSort(sort string, hasSearch bool) bson.D {
	switch sort {
	case "price_asc":
		return bson.D{{Key: "price_satang", Value: 1}, {Key: "_id", Value: 1}}
	case "price_desc":
		return bson.D{{Key: "price_satang", Value: -1}, {Key: "_id", Value: -1}}
	case "rating":
		return bson.D{{Key: "rating_average", Value: -1}, {Key: "rating_count", Value: -1}, {Key: "_id", Value: -1}}
	case "popular":
		return bson.D{{Key: "wishlist_count", Value: -1}, {Key: "unique_view_count", Value: -1}, {Key: "_id", Value: -1}}
	case "bestseller":
		return bson.D{{Key: "sold_count", Value: -1}, {Key: "rating_average", Value: -1}, {Key: "_id", Value: -1}}
	case "relevance":
		if hasSearch {
			return bson.D{{Key: "score", Value: bson.M{"$meta": "textScore"}}, {Key: "_id", Value: -1}}
		}
	}
	return bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}
}

func (r *ProductRepository) FindAllAdmin(ctx context.Context) ([]model.Product, error) {
	cursor, err := r.collection.Find(ctx, bson.M{}, options.Find().SetSort(bson.D{{Key: "created_at", Value: -1}}))
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var products []model.Product
	if err := cursor.All(ctx, &products); err != nil {
		return nil, err
	}
	return products, nil
}

func (r *ProductRepository) FindByID(ctx context.Context, id model.ID) (*model.Product, error) {
	var product model.Product
	err := r.collection.FindOne(ctx, bson.M{"_id": id}).Decode(&product)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &product, err
}

func (r *ProductRepository) FindByIDs(ctx context.Context, ids []model.ID) ([]model.Product, error) {
	if len(ids) == 0 {
		return []model.Product{}, nil
	}
	cursor, err := r.collection.Find(ctx, bson.M{"_id": bson.M{"$in": ids}})
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var unordered []model.Product
	if err := cursor.All(ctx, &unordered); err != nil {
		return nil, err
	}
	byID := make(map[model.ID]model.Product, len(unordered))
	for _, product := range unordered {
		byID[product.ID] = product
	}
	products := make([]model.Product, 0, len(unordered))
	for _, id := range ids {
		if product, ok := byID[id]; ok {
			products = append(products, product)
		}
	}
	return products, nil
}

func (r *ProductRepository) FindBySeller(ctx context.Context, sellerID model.ID) ([]model.Product, error) {
	cursor, err := r.collection.Find(
		ctx,
		bson.M{"seller_id": sellerID},
		options.Find().SetSort(bson.D{
			{Key: "updated_at", Value: -1},
			{Key: "_id", Value: -1},
		}),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var products []model.Product
	if err := cursor.All(ctx, &products); err != nil {
		return nil, err
	}
	return products, nil
}

func (r *ProductRepository) Update(
	ctx context.Context,
	id, sellerID model.ID,
	product model.Product,
) (bool, error) {
	result, err := r.collection.UpdateOne(ctx, bson.M{"_id": id, "seller_id": sellerID}, bson.M{"$set": bson.M{
		"name": product.Name, "description": product.Description, "price": product.Price,
		"price_satang": product.PriceSatang, "stock": product.Stock, "category": product.Category,
		"images": product.Images, "variants": product.Variants, "updated_at": time.Now().UTC(),
		"specifications": product.Specifications, "size_table": product.SizeTable,
	}})
	return result.MatchedCount > 0, err
}

func (r *ProductRepository) SetHidden(ctx context.Context, id, sellerID model.ID, hidden bool, publishAt *time.Time) (bool, error) {
	set, unset := bson.M{"updated_at": time.Now().UTC()}, bson.M{}
	if hidden {
		set["hidden"] = true
	} else {
		unset["hidden"], unset["unannounced"] = "", ""
	}
	if hidden && publishAt != nil {
		set["publish_at"] = publishAt.UTC()
	} else {
		unset["publish_at"] = ""
	}
	change := bson.M{"$set": set}
	if len(unset) > 0 {
		change["$unset"] = unset
	}
	result, err := r.collection.UpdateOne(ctx, bson.M{"_id": id, "seller_id": sellerID}, change)
	if err != nil {
		return false, err
	}
	return result.MatchedCount > 0, nil
}

func (r *ProductRepository) ChangeMany(
	ctx context.Context, ids []model.ID, sellerID model.ID, change model.ProductBulkChange,
) error {
	set := bson.M{"updated_at": time.Now().UTC()}
	update := bson.M{"$set": set}
	switch {
	case change.Category != nil:
		set["category"] = *change.Category
	case *change.Hidden:
		set["hidden"] = true
	default:
		update["$unset"] = bson.M{"hidden": "", "unannounced": "", "publish_at": ""}
	}
	_, err := r.collection.UpdateMany(ctx, bson.M{"_id": bson.M{"$in": ids}, "seller_id": sellerID}, update)
	return err
}

func (r *ProductRepository) SetQuantityDiscount(
	ctx context.Context, id, sellerID model.ID, discount *model.QuantityDiscount,
) (bool, error) {
	change := bson.M{"$set": bson.M{"updated_at": time.Now().UTC(), "quantity_discount": discount}}
	if discount == nil {
		change = bson.M{
			"$set": bson.M{"updated_at": time.Now().UTC()}, "$unset": bson.M{"quantity_discount": ""},
		}
	}
	result, err := r.collection.UpdateOne(ctx, bson.M{"_id": id, "seller_id": sellerID}, change)
	if err != nil {
		return false, err
	}
	return result.MatchedCount > 0, nil
}

func (r *ProductRepository) PublishDue(ctx context.Context, now time.Time) (*model.Product, error) {
	var product model.Product
	err := r.collection.FindOneAndUpdate(ctx,
		bson.M{"publish_at": bson.M{"$lte": now.UTC()}, "hidden": true},
		bson.M{"$set": bson.M{"updated_at": now.UTC()}, "$unset": bson.M{
			"hidden": "", "publish_at": "", "unannounced": "",
		}},
		options.FindOneAndUpdate().SetSort(bson.D{{Key: "publish_at", Value: 1}}).SetReturnDocument(options.After),
	).Decode(&product)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &product, nil
}

func (r *ProductRepository) Delete(ctx context.Context, id, sellerID model.ID) (bool, error) {
	result, err := r.collection.DeleteOne(ctx, bson.M{"_id": id, "seller_id": sellerID})
	return result.DeletedCount > 0, err
}

func (r *ProductRepository) DeleteAny(ctx context.Context, id model.ID) (bool, error) {
	result, err := r.collection.DeleteOne(ctx, bson.M{"_id": id})
	return result.DeletedCount > 0, err
}

func (r *ProductRepository) ReserveStock(
	ctx context.Context,
	id model.ID,
	variantID string,
	quantity int,
) (bool, error) {
	if variantID != "" {
		result, err := r.collection.UpdateOne(
			ctx,
			bson.M{
				"_id": id, "hidden": notHidden,
				"variants": bson.M{"$elemMatch": bson.M{
					"id": variantID, "active": true, "stock": bson.M{"$gte": quantity},
				}},
			},
			bson.M{
				"$inc": bson.M{"variants.$[variant].stock": -quantity, "stock": -quantity},
				"$set": bson.M{"updated_at": time.Now().UTC()},
			},
			options.UpdateOne().SetArrayFilters([]interface{}{
				bson.M{"variant.id": variantID, "variant.active": true, "variant.stock": bson.M{"$gte": quantity}},
			}),
		)
		if err != nil {
			return false, err
		}
		return result.ModifiedCount == 1, nil
	}
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{
			"_id": id, "hidden": notHidden, "stock": bson.M{"$gte": quantity},
			"variants.0": bson.M{"$exists": false},
		},
		bson.M{"$inc": bson.M{"stock": -quantity}, "$set": bson.M{"updated_at": time.Now().UTC()}},
	)
	if err != nil {
		return false, err
	}
	return result.ModifiedCount == 1, nil
}

func (r *ProductRepository) RestoreStock(
	ctx context.Context,
	id model.ID,
	variantID string,
	quantity int,
) error {
	if quantity < 1 {
		return nil
	}
	if variantID != "" {
		_, err := r.collection.UpdateOne(
			ctx,
			bson.M{"_id": id, "variants.id": variantID},
			bson.M{
				"$inc": bson.M{
					"variants.$[variant].stock": quantity,
					"stock":                     quantity,
				},
				"$set": bson.M{"updated_at": time.Now().UTC()},
			},
			options.UpdateOne().SetArrayFilters([]any{
				bson.M{"variant.id": variantID},
			}),
		)
		return err
	}
	_, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": id},
		bson.M{
			"$inc": bson.M{"stock": quantity},
			"$set": bson.M{"updated_at": time.Now().UTC()},
		},
	)
	return err
}

func (r *ProductRepository) UpdateRating(
	ctx context.Context,
	id model.ID,
	summary model.ReviewSummary,
) error {
	_, err := r.collection.UpdateOne(ctx, bson.M{"_id": id}, bson.M{"$set": bson.M{
		"rating_average": summary.Average,
		"rating_count":   summary.Count,
		"updated_at":     time.Now().UTC(),
	}})
	return err
}

func (r *ProductRepository) IncrementWishlist(ctx context.Context, id model.ID, delta int64) error {
	_, err := r.collection.UpdateOne(ctx, bson.M{"_id": id}, bson.M{
		"$inc": bson.M{"wishlist_count": delta},
		"$set": bson.M{"updated_at": time.Now().UTC()},
	})
	return err
}

func (r *ProductRepository) IncrementUniqueViews(ctx context.Context, id model.ID, delta int64) error {
	_, err := r.collection.UpdateOne(ctx, bson.M{"_id": id}, bson.M{
		"$inc": bson.M{"unique_view_count": delta},
		"$set": bson.M{"updated_at": time.Now().UTC()},
	})
	return err
}

func (r *ProductRepository) CountBySeller(
	ctx context.Context,
	sellerID model.ID,
	lowStockThreshold int,
) (int64, int64, error) {
	total, err := r.collection.CountDocuments(ctx, bson.M{"seller_id": sellerID})
	if err != nil {
		return 0, 0, err
	}
	lowStock, err := r.collection.CountDocuments(ctx, bson.M{
		"seller_id": sellerID,
		"stock":     bson.M{"$lte": lowStockThreshold},
	})
	return total, lowStock, err
}

func (r *ProductRepository) CategoriesBySeller(
	ctx context.Context,
	sellerID model.ID,
) ([]string, error) {
	var categories []string
	err := r.collection.Distinct(
		ctx,
		"category",
		bson.M{"seller_id": sellerID, "category": bson.M{"$ne": ""}, "hidden": notHidden},
	).Decode(&categories)
	if categories == nil {
		categories = []string{}
	}
	return categories, err
}

// RecordPaidSales notes, in the payment's transaction, that the checkout's
// orders were paid. Adding them to the products' sold_count is left to the
// sales projection worker: customers paying for the same product at the same
// moment would otherwise all write that product, and MongoDB restarts the
// whole payment for each one that loses.
func (r *ProductRepository) RecordPaidSales(
	ctx context.Context,
	checkoutID model.ID,
	orderIDs []model.ID,
) error {
	if checkoutID.IsZero() || len(orderIDs) == 0 {
		return nil
	}
	_, err := r.salesEvents.InsertOne(ctx, bson.M{
		"_id": checkoutID, "order_ids": orderIDs, "pending": true,
		"created_at": time.Now().UTC(),
	})
	if mongo.IsDuplicateKeyError(err) {
		return nil
	}
	return err
}

// PendingPaidSales reads up to limit paid checkouts that are not in
// sold_count yet, oldest first, added up per product.
func (r *ProductRepository) PendingPaidSales(
	ctx context.Context,
	limit int,
) (model.PaidSales, error) {
	sales := model.PaidSales{Units: map[model.ID]int64{}}
	cursor, err := r.salesEvents.Find(ctx, bson.M{"pending": true},
		options.Find().SetSort(bson.D{{Key: "created_at", Value: 1}}).SetLimit(int64(limit)))
	if err != nil {
		return sales, err
	}
	var events []struct {
		ID       model.ID   `bson:"_id"`
		OrderIDs []model.ID `bson:"order_ids"`
	}
	if err := cursor.All(ctx, &events); err != nil {
		return sales, err
	}
	var orderIDs []model.ID
	for _, event := range events {
		sales.CheckoutIDs = append(sales.CheckoutIDs, event.ID)
		orderIDs = append(orderIDs, event.OrderIDs...)
	}
	if len(orderIDs) == 0 {
		return sales, nil
	}
	cursor, err = r.orders.Find(
		ctx,
		bson.M{"_id": bson.M{"$in": orderIDs}},
		options.Find().SetProjection(bson.M{"items.product_id": 1, "items.quantity": 1}),
	)
	if err != nil {
		return sales, err
	}
	var orders []model.Order
	if err := cursor.All(ctx, &orders); err != nil {
		return sales, err
	}
	for _, order := range orders {
		for _, item := range order.Items {
			if item.Quantity > 0 {
				sales.Units[item.ProductID] += int64(item.Quantity)
			}
		}
	}
	return sales, nil
}

// ApplyPaidSales adds the sales to sold_count and marks their checkouts as
// counted. It must run in a transaction, and reports false when another
// worker counted some of them first: the caller then rolls back, so no sale
// counts twice.
func (r *ProductRepository) ApplyPaidSales(
	ctx context.Context,
	sales model.PaidSales,
) (bool, error) {
	if len(sales.CheckoutIDs) == 0 {
		return true, nil
	}
	// Products first: a transaction reads the state of its first operation,
	// so the busy documents are written while that state is newest.
	if len(sales.Units) > 0 {
		writes := make([]mongo.WriteModel, 0, len(sales.Units))
		now := time.Now().UTC()
		for productID, units := range sales.Units {
			writes = append(writes, mongo.NewUpdateOneModel().
				SetFilter(bson.M{"_id": productID}).
				SetUpdate(bson.M{
					"$inc": bson.M{"sold_count": units},
					"$set": bson.M{"updated_at": now},
				}))
		}
		if _, err := r.collection.BulkWrite(ctx, writes); err != nil {
			return false, err
		}
	}
	result, err := r.salesEvents.UpdateMany(ctx,
		bson.M{"_id": bson.M{"$in": sales.CheckoutIDs}, "pending": true},
		bson.M{"$unset": bson.M{"pending": "", "order_ids": ""}},
	)
	if err != nil {
		return false, err
	}
	return result.ModifiedCount == int64(len(sales.CheckoutIDs)), nil
}

// PageAdmin returns one page of all products matching search (name, shop or
// category), newest first.
func (r *ProductRepository) PageAdmin(
	ctx context.Context,
	page model.PageRequest,
	search string,
) ([]model.Product, model.PageMeta, error) {
	filter := searchFilter(search, "name", "seller_name", "category")
	return findPage[model.Product](ctx, r.collection, filter,
		bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}, page)
}

// PageBySeller returns one page of a seller's products, recently updated first.
func (r *ProductRepository) PageBySeller(
	ctx context.Context,
	sellerID model.ID,
	page model.PageRequest,
) ([]model.Product, model.PageMeta, error) {
	return findPage[model.Product](ctx, r.collection, bson.M{"seller_id": sellerID},
		bson.D{{Key: "updated_at", Value: -1}, {Key: "_id", Value: -1}}, page)
}

// loadSearchVocabulary reads the names and categories of at most
// searchVocabularyProducts products on sale and keeps them for
// searchVocabularyTTL.
func (r *ProductRepository) loadSearchVocabulary(ctx context.Context) (*searchVocabulary, error) {
	r.vocabularyMu.Lock()
	defer r.vocabularyMu.Unlock()
	if r.vocabulary != nil && time.Since(r.vocabularyBuilt) < searchVocabularyTTL {
		return r.vocabulary, nil
	}
	cursor, err := r.collection.Find(ctx, bson.M{"hidden": bson.M{"$ne": true}}, options.Find().
		SetProjection(bson.M{"name": 1, "category": 1}).
		SetLimit(searchVocabularyProducts))
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	vocabulary := &searchVocabulary{words: map[string]int{}}
	for cursor.Next(ctx) {
		var product struct {
			Name     string `bson:"name"`
			Category string `bson:"category"`
		}
		if err := cursor.Decode(&product); err != nil {
			return nil, err
		}
		for _, word := range searchVocabularyWords(product.Name, product.Category) {
			vocabulary.words[word]++
		}
		if text := product.Name + "\n" + product.Category; strings.ContainsFunc(text, isThai) {
			vocabulary.thai = append(vocabulary.thai, newThaiText(text))
		}
	}
	if err := cursor.Err(); err != nil {
		return nil, err
	}
	r.vocabulary, r.vocabularyBuilt = vocabulary, time.Now()
	return vocabulary, nil
}
