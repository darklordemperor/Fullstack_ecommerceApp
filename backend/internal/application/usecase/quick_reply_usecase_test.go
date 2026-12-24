package usecase

import (
	"context"
	"errors"
	"fmt"
	"slices"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type quickReplyFake struct {
	domain.QuickReplyRepository
	saved []string
}

func (f *quickReplyFake) Save(_ context.Context, _ model.ID, texts []string) error {
	f.saved = texts
	return nil
}

func TestQuickRepliesAreTrimmedAndLimited(t *testing.T) {
	many := make([]string, model.MaxQuickReplies+1)
	for i := range many {
		many[i] = fmt.Sprintf("Reply %d", i)
	}
	for name, test := range map[string]struct {
		texts, want []string
	}{
		"trimmed, in order, once each": {[]string{" Yes, in stock ", "We ship today", "Yes, in stock"}, []string{"Yes, in stock", "We ship today"}},
		"none":                         {nil, []string{}},
		"the most":                     {many[1:], many[1:]},
		"longest Thai text":            {[]string{strings.Repeat("ก", model.QuickReplyMaxLength)}, []string{strings.Repeat("ก", model.QuickReplyMaxLength)}},
		"too many":                     {many, nil},
		"empty text":                   {[]string{"  "}, nil},
		"too long":                     {[]string{strings.Repeat("a", model.QuickReplyMaxLength+1)}, nil},
	} {
		t.Run(name, func(t *testing.T) {
			replies := &quickReplyFake{}
			saved, err := NewQuickReplyUsecase(replies).Save(t.Context(), model.NewID(), test.texts)
			if test.want == nil {
				if !errors.Is(err, domain.ErrInvalidQuickReplies) || replies.saved != nil {
					t.Fatalf("saved %q, err %v", replies.saved, err)
				}
				return
			}
			if err != nil || !slices.Equal(saved, test.want) || !slices.Equal(replies.saved, test.want) {
				t.Fatalf("saved %q (%q), err %v", saved, replies.saved, err)
			}
		})
	}
}
