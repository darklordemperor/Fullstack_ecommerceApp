package repository

import (
	"context"
	"fmt"
	"strings"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// inlineImageField is one place documents keep an image reference. array is
// the path of an array of strings or subdocuments, element the field inside
// each subdocument ("" for an array of strings), scalar a plain string field.
type inlineImageField struct {
	collection string
	scalar     string
	array      string
	element    string
}

// inlineImageFields lists every stored copy of product and profile images:
// products, profile photos, and the line snapshots of carts, orders and
// checkout receipts.
var inlineImageFields = []inlineImageField{
	{collection: "products", array: "images"},
	{collection: "users", scalar: "profile_image"},
	{collection: "carts", array: "items", element: "image"},
	{collection: "orders", array: "items", element: "image"},
	{collection: "checkout_requests", array: "cart.items", element: "image"},
}

func (f inlineImageField) path() string {
	switch {
	case f.scalar != "":
		return f.scalar
	case f.element != "":
		return f.array + "." + f.element
	default:
		return f.array
	}
}

type LegacyImageRepository struct {
	db *mongo.Database
}

var _ domain.LegacyImageRepository = (*LegacyImageRepository)(nil)

func NewLegacyImageRepository(db *mongo.Database) *LegacyImageRepository {
	return &LegacyImageRepository{db: db}
}

func (r *LegacyImageRepository) NextInlineImages(
	ctx context.Context,
	limit int,
	skip map[string]bool,
) ([]string, error) {
	found := make([]string, 0, limit)
	seen := map[string]bool{}
	for _, field := range inlineImageFields {
		path := field.path()
		cursor, err := r.db.Collection(field.collection).Find(ctx,
			bson.M{path: bson.Regex{Pattern: "^data:"}},
			options.Find().SetProjection(bson.M{path: 1}),
		)
		if err != nil {
			return nil, fmt.Errorf("find inline images in %s: %w", field.collection, err)
		}
		for cursor.Next(ctx) {
			for _, value := range inlineValues(cursor.Current, path) {
				if skip[value] || seen[value] {
					continue
				}
				seen[value] = true
				found = append(found, value)
				if len(found) == limit {
					_ = cursor.Close(ctx)
					return found, nil
				}
			}
		}
		err = cursor.Err()
		_ = cursor.Close(ctx)
		if err != nil {
			return nil, fmt.Errorf("read inline images in %s: %w", field.collection, err)
		}
	}
	return found, nil
}

func (r *LegacyImageRepository) ReplaceInlineImage(
	ctx context.Context,
	inline, url string,
) (int64, error) {
	var changed int64
	for _, field := range inlineImageFields {
		collection := r.db.Collection(field.collection)
		var (
			update bson.M
			opts   = options.UpdateMany()
		)
		switch {
		case field.scalar != "":
			update = bson.M{"$set": bson.M{field.scalar: url}}
		case field.element != "":
			update = bson.M{"$set": bson.M{field.array + ".$[img]." + field.element: url}}
			opts.SetArrayFilters([]any{bson.M{"img." + field.element: inline}})
		default:
			update = bson.M{"$set": bson.M{field.array + ".$[img]": url}}
			opts.SetArrayFilters([]any{bson.M{"img": inline}})
		}
		result, err := collection.UpdateMany(ctx, bson.M{field.path(): inline}, update, opts)
		if err != nil {
			return changed, fmt.Errorf("replace inline image in %s: %w", field.collection, err)
		}
		changed += result.ModifiedCount
	}
	return changed, nil
}

// inlineValues returns the data URLs found at a dotted path, walking through
// arrays of strings or subdocuments.
func inlineValues(doc bson.Raw, path string) []string {
	var values []string
	var walk func(value bson.RawValue, rest []string)
	walk = func(value bson.RawValue, rest []string) {
		switch value.Type {
		case bson.TypeArray:
			elements, err := value.Array().Values()
			if err != nil {
				return
			}
			for _, element := range elements {
				walk(element, rest)
			}
		case bson.TypeEmbeddedDocument:
			if len(rest) == 0 {
				return
			}
			next, err := value.Document().LookupErr(rest[0])
			if err != nil {
				return
			}
			walk(next, rest[1:])
		case bson.TypeString:
			if len(rest) == 0 && model.IsInlineImage(value.StringValue()) {
				values = append(values, value.StringValue())
			}
		}
	}
	parts := strings.Split(path, ".")
	first, err := doc.LookupErr(parts[0])
	if err != nil {
		return nil
	}
	walk(first, parts[1:])
	return values
}
