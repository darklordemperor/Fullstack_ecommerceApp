package repository

import (
	"context"
	"regexp"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// searchFilter matches records in which every term of search appears,
// case-insensitively, in at least one of fields; a term that is a whole ID
// also matches the record with that _id. Terms are escaped, so the input is
// never interpreted as a regular expression. A blank search matches all.
//
// The unanchored patterns cannot use an index. That is acceptable for the
// admin lists this serves: they are paged and admin-only.
func searchFilter(search string, fields ...string) bson.M {
	terms := model.SearchTerms(search)
	if len(terms) == 0 {
		return bson.M{}
	}
	clauses := make(bson.A, 0, len(terms))
	for _, term := range terms {
		pattern := bson.Regex{Pattern: regexp.QuoteMeta(term), Options: "i"}
		anyField := make(bson.A, 0, len(fields)+1)
		for _, field := range fields {
			anyField = append(anyField, bson.M{field: pattern})
		}
		if id, err := model.IDFromHex(term); err == nil {
			anyField = append(anyField, bson.M{"_id": id})
		}
		clauses = append(clauses, bson.M{"$or": anyField})
	}
	return bson.M{"$and": clauses}
}

// allOf combines filters, skipping empty ones: no conditions match all.
func allOf(filters ...bson.M) bson.M {
	conditions := make([]bson.M, 0, len(filters))
	for _, filter := range filters {
		if len(filter) > 0 {
			conditions = append(conditions, filter)
		}
	}
	switch len(conditions) {
	case 0:
		return bson.M{}
	case 1:
		return conditions[0]
	}
	return bson.M{"$and": conditions}
}

// findPage counts the records matching filter and reads one page of them in
// sort order. It always returns a non-nil slice so responses encode [].
func findPage[T any](
	ctx context.Context,
	collection *mongo.Collection,
	filter any,
	sort bson.D,
	page model.PageRequest,
) ([]T, model.PageMeta, error) {
	total, err := countMatching(ctx, collection, filter)
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	cursor, err := collection.Find(ctx, filter, options.Find().
		SetSort(sort).
		SetSkip(page.Skip()).
		SetLimit(int64(page.Limit)))
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	defer cursor.Close(ctx)
	items := []T{}
	if err := cursor.All(ctx, &items); err != nil {
		return nil, model.PageMeta{}, err
	}
	return items, model.NewPageMeta(page, total), nil
}

// countMatching counts the records matching filter. An empty filter (an
// unfiltered admin list, the whole catalog) reads the collection's document
// count from its metadata instead: CountDocuments runs an aggregation that
// scans every document, 200,000 orders per admin page in the load test. The
// estimate is exact except after an unclean shutdown, which is acceptable for
// a page total. It cannot run inside a transaction; list reads never do.
func countMatching(ctx context.Context, collection *mongo.Collection, filter any) (int64, error) {
	if isEmptyFilter(filter) {
		return collection.EstimatedDocumentCount(ctx)
	}
	return collection.CountDocuments(ctx, filter)
}

func isEmptyFilter(filter any) bool {
	switch f := filter.(type) {
	case nil:
		return true
	case bson.M:
		return len(f) == 0
	case bson.D:
		return len(f) == 0
	}
	return false
}
