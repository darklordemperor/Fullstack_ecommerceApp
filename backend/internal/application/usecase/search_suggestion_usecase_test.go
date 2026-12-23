package usecase

import (
	"context"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

type suggestionsFake struct{ asked []string }

func (f *suggestionsFake) Products(_ context.Context, text string, _ int) ([]model.ProductSuggestion, error) {
	f.asked = append(f.asked, text)
	return []model.ProductSuggestion{{Name: "โคมไฟ"}}, nil
}

func (f *suggestionsFake) Shops(context.Context, string, int) ([]model.ShopSuggestion, error) {
	return nil, nil
}

func TestSuggestOnlyCompletesTextOfAUsefulLength(t *testing.T) {
	fake := &suggestionsFake{}
	uc := NewSearchSuggestionUsecase(fake)
	for _, typed := range []string{"", " a ", "ค", strings.Repeat("ค", model.MaxSuggestionQuery+1)} {
		result, err := uc.Suggest(context.Background(), typed)
		if err != nil || result.Products == nil || len(result.Products) != 0 || result.Shops == nil {
			t.Errorf("Suggest(%q) = %+v, %v; want empty lists", typed, result, err)
		}
	}
	if len(fake.asked) != 0 {
		t.Fatalf("the database was asked for %q", fake.asked)
	}
	result, err := uc.Suggest(context.Background(), "  โคม   ไฟ ")
	if err != nil || len(result.Products) != 1 || fake.asked[0] != "โคม ไฟ" {
		t.Fatalf("Suggest = %+v, %v, asked %q", result, err, fake.asked)
	}
}
