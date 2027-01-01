package usecase

import (
	"context"
	"log/slog"
	"strings"
	"time"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// shopProfiles reads a shop's days off and holiday.
type shopProfiles interface {
	FindBySellerID(ctx context.Context, sellerID model.ID) (*model.SellerProfile, error)
}

// ChatAutoReplyUsecase keeps what a shop answers by itself while it is away
// and decides when it does.
type ChatAutoReplyUsecase struct {
	replies domain.ChatAutoReplyRepository
	shops   shopProfiles
}

func NewChatAutoReplyUsecase(replies domain.ChatAutoReplyRepository, shops shopProfiles) *ChatAutoReplyUsecase {
	return &ChatAutoReplyUsecase{replies: replies, shops: shops}
}

func (u *ChatAutoReplyUsecase) Get(ctx context.Context, sellerID model.ID) (*model.ChatAutoReply, error) {
	reply, err := u.replies.Get(ctx, sellerID)
	if err == nil && reply == nil {
		defaults := model.DefaultChatAutoReply()
		reply = &defaults
	}
	return reply, err
}

func (u *ChatAutoReplyUsecase) Save(
	ctx context.Context, sellerID model.ID, reply model.ChatAutoReply,
) (*model.ChatAutoReply, error) {
	reply.Text = strings.TrimSpace(reply.Text)
	if !reply.ValidHours() || utf8.RuneCountInString(reply.Text) > model.ChatAutoReplyMaxLength ||
		(reply.Enabled && reply.Text == "") {
		return nil, domain.ErrInvalidChatAutoReply
	}
	if err := u.replies.Save(ctx, sellerID, reply); err != nil {
		return nil, err
	}
	return &reply, nil
}

// textFor is what the shop answers at now; empty when it says nothing.
func (u *ChatAutoReplyUsecase) textFor(ctx context.Context, sellerID model.ID, now time.Time) (string, error) {
	reply, err := u.replies.Get(ctx, sellerID)
	if err != nil || reply == nil || !reply.Enabled {
		return "", err
	}
	shop, err := u.shops.FindBySellerID(ctx, sellerID)
	if err != nil {
		return "", err
	}
	if shop == nil {
		shop = &model.SellerProfile{}
	}
	if !reply.Away(now, *shop) {
		return "", nil
	}
	return reply.Text, nil
}

// WithAutoReply lets shops answer by themselves while they are away.
func (u *ChatUsecase) WithAutoReply(autoReply *ChatAutoReplyUsecase) *ChatUsecase {
	u.autoReply = autoReply
	return u
}

// answerWhileAway posts the shop's automatic answer to a customer's message.
// It is best effort: the customer's message is stored either way.
func (u *ChatUsecase) answerWhileAway(ctx context.Context, conversation *model.Conversation) {
	if u.autoReply == nil {
		return
	}
	now := u.now()
	text, err := u.autoReply.textFor(ctx, conversation.SellerID, now)
	sent := false
	if err == nil && text != "" {
		err = u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
			var err error
			sent, err = u.chats.AddAutomaticMessage(txCtx, &model.ChatMessage{
				ConversationID: conversation.ID, SenderID: conversation.SellerID,
				SenderSide: model.ChatSideSeller, Body: text, Automatic: true, CreatedAt: now,
			}, now.Add(-model.ChatAutoReplyPause))
			return err
		})
	}
	if err != nil {
		slog.WarnContext(ctx, "automatic chat answer failed", "error", err)
		return
	}
	if sent {
		u.publish(ctx, conversation.ID)
	}
}
