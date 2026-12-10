package repository

import (
	"regexp"
	"sort"
	"strings"
	"unicode"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// Search relevance weights: a term in the name counts most, more again when
// the name starts with it, then the category, then the description. The text
// index's own score (for non-Thai words) is added on top.
const (
	rankNameMatch        = 8
	rankNamePrefix       = 4
	rankCategoryMatch    = 3
	rankDescriptionMatch = 1
	rankTextScoreFactor  = 2
)

// relevanceScore is the aggregation expression that ranks a product for the
// search terms. useText adds the $text score, which needs a $text match in the
// same pipeline.
func relevanceScore(terms []string, useText bool) bson.M {
	parts := bson.A{}
	matches := func(field, pattern string) bson.M {
		return bson.M{"$regexMatch": bson.M{
			"input":   bson.M{"$ifNull": bson.A{"$" + field, ""}},
			"regex":   pattern,
			"options": "i",
		}}
	}
	points := func(condition bson.M, value int) bson.M {
		return bson.M{"$cond": bson.A{condition, value, 0}}
	}
	for _, term := range terms {
		quoted := regexp.QuoteMeta(term)
		parts = append(parts,
			points(matches("name", quoted), rankNameMatch),
			points(matches("name", "^"+quoted), rankNamePrefix),
			points(matches("category", quoted), rankCategoryMatch),
			points(matches("description", quoted), rankDescriptionMatch),
		)
	}
	if useText {
		parts = append(parts, bson.M{"$multiply": bson.A{bson.M{"$meta": "textScore"}, rankTextScoreFactor}})
	}
	return bson.M{"$add": parts}
}

// searchVocabularyWords splits product names and categories into the words
// a misspelled search can be corrected to: lower case, at least three
// letters, and no Thai (Thai has no spaces to split words on).
func searchVocabularyWords(texts ...string) []string {
	var words []string
	for _, text := range texts {
		for _, word := range strings.FieldsFunc(strings.ToLower(text), func(r rune) bool {
			return !unicode.IsLetter(r) && !unicode.IsDigit(r)
		}) {
			if len([]rune(word)) >= 3 && !strings.ContainsFunc(word, isThai) {
				words = append(words, word)
			}
		}
	}
	return words
}

// correctSearch replaces each misspelled non-Thai term of four letters or
// more with the closest vocabulary word: one edit away for words up to six
// letters, two for longer ones; ties go to the more common word, then the
// alphabetically first. It reports whether anything changed.
func correctSearch(terms []string, vocabulary map[string]int) ([]string, bool) {
	corrected := make([]string, len(terms))
	changed := false
	for i, term := range terms {
		corrected[i] = term
		lower := strings.ToLower(term)
		length := len([]rune(lower))
		if length < 4 || strings.ContainsFunc(lower, isThai) || vocabulary[lower] > 0 {
			continue
		}
		maxDistance := 1
		if length >= 7 {
			maxDistance = 2
		}
		candidates := make([]string, 0, len(vocabulary))
		for word := range vocabulary {
			candidates = append(candidates, word)
		}
		sort.Strings(candidates)
		best, bestDistance := "", maxDistance+1
		for _, word := range candidates {
			if abs(len([]rune(word))-length) > maxDistance {
				continue
			}
			distance := editDistance(lower, word)
			if distance < bestDistance ||
				(distance == bestDistance && best != "" && vocabulary[word] > vocabulary[best]) {
				best, bestDistance = word, distance
			}
		}
		if best != "" && bestDistance <= maxDistance {
			corrected[i] = best
			changed = true
		}
	}
	return corrected, changed
}

// editDistance is the optimal string alignment distance: insertions,
// deletions, substitutions and swaps of neighbouring letters count one each.
func editDistance(a, b string) int {
	x, y := []rune(a), []rune(b)
	rows := make([][]int, len(x)+1)
	for i := range rows {
		rows[i] = make([]int, len(y)+1)
		rows[i][0] = i
	}
	for j := range rows[0] {
		rows[0][j] = j
	}
	for i := 1; i <= len(x); i++ {
		for j := 1; j <= len(y); j++ {
			cost := 1
			if x[i-1] == y[j-1] {
				cost = 0
			}
			rows[i][j] = min(rows[i-1][j]+1, rows[i][j-1]+1, rows[i-1][j-1]+cost)
			if i > 1 && j > 1 && x[i-1] == y[j-2] && x[i-2] == y[j-1] {
				rows[i][j] = min(rows[i][j], rows[i-2][j-2]+1)
			}
		}
	}
	return rows[len(x)][len(y)]
}

func abs(n int) int {
	if n < 0 {
		return -n
	}
	return n
}

// searchTermsOf is model.SearchTerms, kept here so the ranking and the
// filter read the same terms.
func searchTermsOf(search string) []string {
	return model.SearchTerms(search)
}
