package usecase

import (
	"context"
	"strings"

	"ecommerce/backend/internal/domain/model"
)

type clientLanguageKey struct{}

// WithClientLanguage remembers the language of the app that sent the request,
// from its Accept-Language header. Checkout stores it on the orders, so their
// emails speak the same language.
func WithClientLanguage(ctx context.Context, acceptLanguage string) context.Context {
	first, _, _ := strings.Cut(acceptLanguage, ",")
	first, _, _ = strings.Cut(first, ";")
	first, _, _ = strings.Cut(first, "-")
	switch language := strings.ToLower(strings.TrimSpace(first)); language {
	case model.LanguageEnglish, model.LanguageThai:
		return context.WithValue(ctx, clientLanguageKey{}, language)
	default:
		return ctx
	}
}

// clientLanguage is empty when the app did not say.
func clientLanguage(ctx context.Context) string {
	language, _ := ctx.Value(clientLanguageKey{}).(string)
	return language
}
