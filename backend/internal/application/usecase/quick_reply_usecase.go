package usecase

import (
	"context"
	"strings"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// QuickReplyUsecase keeps the short answers a shop reuses in its chats. They
// are one small list, so it is read and saved whole, in the seller's order.
type QuickReplyUsecase struct {
	replies domain.QuickReplyRepository
}

func NewQuickReplyUsecase(replies domain.QuickReplyRepository) *QuickReplyUsecase {
	return &QuickReplyUsecase{replies: replies}
}

func (u *QuickReplyUsecase) List(ctx context.Context, sellerID model.ID) ([]string, error) {
	return u.replies.Get(ctx, sellerID)
}

// Save replaces the list. Texts are trimmed and a repeated one is kept once.
func (u *QuickReplyUsecase) Save(ctx context.Context, sellerID model.ID, texts []string) ([]string, error) {
	saved := make([]string, 0, min(len(texts), model.MaxQuickReplies))
	seen := make(map[string]bool, len(texts))
	for _, text := range texts {
		text = strings.TrimSpace(text)
		if text == "" || utf8.RuneCountInString(text) > model.QuickReplyMaxLength {
			return nil, domain.ErrInvalidQuickReplies
		}
		if seen[text] {
			continue
		}
		if len(saved) == model.MaxQuickReplies {
			return nil, domain.ErrInvalidQuickReplies
		}
		seen[text] = true
		saved = append(saved, text)
	}
	if err := u.replies.Save(ctx, sellerID, saved); err != nil {
		return nil, err
	}
	return saved, nil
}
