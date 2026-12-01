package model

import "strings"

// Admin list search: at most MaxListSearchLength characters, split into at
// most MaxListSearchTerms whitespace-separated terms.
const (
	MaxListSearchLength = 100
	MaxListSearchTerms  = 5
)

// SearchTerms splits a list search into its distinct terms, keeping the
// first MaxListSearchTerms. An empty or blank search has no terms.
func SearchTerms(search string) []string {
	terms := make([]string, 0, MaxListSearchTerms)
	seen := map[string]bool{}
	for _, term := range strings.Fields(search) {
		key := strings.ToLower(term)
		if seen[key] {
			continue
		}
		seen[key] = true
		terms = append(terms, term)
		if len(terms) == MaxListSearchTerms {
			break
		}
	}
	return terms
}

// List endpoints that used to return every record now return one page.
// DefaultListLimit keeps the first page as large as clients can show at once,
// so clients that never send page/limit still see their recent records.
const (
	DefaultListLimit = 100
	MaxListLimit     = 100
)

// PageRequest is a normalized 1-based page and page size.
type PageRequest struct {
	Page  int
	Limit int
}

// NewPageRequest clamps a requested page: page < 1 becomes 1, a missing or
// non-positive limit becomes DefaultListLimit and a limit over MaxListLimit
// becomes MaxListLimit.
func NewPageRequest(page, limit int) PageRequest {
	if page < 1 {
		page = 1
	}
	if limit < 1 {
		limit = DefaultListLimit
	}
	if limit > MaxListLimit {
		limit = MaxListLimit
	}
	return PageRequest{Page: page, Limit: limit}
}

// Skip is the number of records before this page.
func (p PageRequest) Skip() int64 {
	return int64(p.Page-1) * int64(p.Limit)
}

// NewPageMeta describes page p of a list holding total records.
func NewPageMeta(p PageRequest, total int64) PageMeta {
	totalPages := 0
	if total > 0 && p.Limit > 0 {
		totalPages = int((total + int64(p.Limit) - 1) / int64(p.Limit))
	}
	return PageMeta{
		Page: p.Page, Limit: p.Limit, Total: total, TotalPages: totalPages,
		HasNext: p.Page < totalPages, HasPrevious: p.Page > 1,
	}
}
