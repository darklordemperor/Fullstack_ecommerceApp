package usecase

import (
	"context"
	"strings"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// SearchSuggestionUsecase completes a search while it is typed.
type SearchSuggestionUsecase struct {
	suggestions domain.SearchSuggestionRepository
}

func NewSearchSuggestionUsecase(suggestions domain.SearchSuggestionRepository) *SearchSuggestionUsecase {
	return &SearchSuggestionUsecase{suggestions: suggestions}
}

// Suggest is empty for text too short, or too long, to complete.
func (u *SearchSuggestionUsecase) Suggest(ctx context.Context, typed string) (*model.SearchSuggestions, error) {
	text := strings.Join(strings.Fields(typed), " ")
	result := &model.SearchSuggestions{Products: []model.ProductSuggestion{}, Shops: []model.ShopSuggestion{}}
	if length := utf8.RuneCountInString(text); length < model.MinSuggestionQuery || length > model.MaxSuggestionQuery {
		return result, nil
	}
	products, err := u.suggestions.Products(ctx, text, model.MaxSuggestedProduct)
	if err != nil {
		return nil, err
	}
	shops, err := u.suggestions.Shops(ctx, text, model.MaxSuggestedShop)
	if err != nil {
		return nil, err
	}
	result.Products = append(result.Products, products...)
	result.Shops = append(result.Shops, shops...)
	return result, nil
}
