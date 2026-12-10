package repository

import (
	"testing"

	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestCatalogSearchFilterKeepsWordSearchForNonThaiTerms(t *testing.T) {
	filter, useText := catalogSearchFilter("  cotton lamp ", "name")
	if !useText || len(filter) != 1 {
		t.Fatalf("filter %v, useText %v", filter, useText)
	}
	if got := filter["$text"].(bson.M)["$search"]; got != "cotton lamp" {
		t.Fatalf("$search = %q", got)
	}
}

func TestCatalogSearchFilterMatchesThaiTermsAsLiteralSubstrings(t *testing.T) {
	filter, useText := catalogSearchFilter("เสื้อ.* สีขาว lamp", "name", "description")
	if !useText || filter["$text"].(bson.M)["$search"] != "lamp" {
		t.Fatalf("the English term must stay a word search: %v", filter)
	}
	clauses := filter["$and"].(bson.A)
	if len(clauses) != 2 {
		t.Fatalf("want one clause per Thai term, got %v", clauses)
	}
	anyField := clauses[0].(bson.M)["$or"].(bson.A)
	if len(anyField) != 2 {
		t.Fatalf("each Thai term must be tried on every field: %v", anyField)
	}
	pattern := anyField[1].(bson.M)["description"].(bson.Regex)
	if pattern.Pattern != `เสื้อ\.\*` || pattern.Options != "i" {
		t.Fatalf("pattern = %+v, want the escaped literal", pattern)
	}
}

func TestCatalogSearchFilterWithOnlyThaiHasNoTextScore(t *testing.T) {
	filter, useText := catalogSearchFilter("คอกลม", "name")
	if useText || filter["$text"] != nil || filter["$and"] == nil {
		t.Fatalf("filter %v, useText %v", filter, useText)
	}
	if filter, useText := catalogSearchFilter("   ", "name"); useText || len(filter) != 0 {
		t.Fatalf("blank search must add no conditions: %v", filter)
	}
}
