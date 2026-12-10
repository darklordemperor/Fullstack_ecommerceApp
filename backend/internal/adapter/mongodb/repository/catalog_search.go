package repository

import (
	"regexp"
	"strings"
	"unicode"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// catalogSearchFilter turns a storefront search into MongoDB conditions over
// the fields of the collection's text index.
//
// MongoDB's text index splits words on spaces and punctuation and has no Thai
// support. Thai is written without spaces between words, so a whole Thai name
// is indexed as one token and a word inside it is never found. Search terms
// containing Thai are therefore matched as literal, case-insensitive
// substrings of any of the fields (every such term must match), and the other
// terms keep the text index's word search and relevance score. useText
// reports whether a $text condition was added, which textScore sorting needs.
func catalogSearchFilter(search string, fields ...string) (filter bson.M, useText bool) {
	filter = bson.M{}
	var words []string
	var substrings bson.A
	for _, term := range model.SearchTerms(search) {
		if !strings.ContainsFunc(term, isThai) {
			words = append(words, term)
			continue
		}
		pattern := bson.Regex{Pattern: regexp.QuoteMeta(term), Options: "i"}
		anyField := make(bson.A, 0, len(fields))
		for _, field := range fields {
			anyField = append(anyField, bson.M{field: pattern})
		}
		substrings = append(substrings, bson.M{"$or": anyField})
	}
	if len(words) > 0 {
		filter["$text"] = bson.M{"$search": strings.Join(words, " ")}
	}
	if len(substrings) > 0 {
		filter["$and"] = substrings
	}
	return filter, len(words) > 0
}

func isThai(r rune) bool {
	return unicode.Is(unicode.Thai, r)
}
