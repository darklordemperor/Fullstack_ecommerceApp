package usecase

import (
	"context"
	"fmt"
	"log/slog"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// ReviewPhotoUsage tells which photo files another review still shows
// (files are content-addressed, so reviews can share one).
type ReviewPhotoUsage interface {
	ReviewPhotosInUse(ctx context.Context, urls []string) (map[string]bool, error)
}

// ContentModeration is what admins need to work the report queue and remove
// reviews, review photos, questions and chat messages.
type ContentModeration struct {
	Reports       domain.ContentReportRepository
	Reviews       domain.EngagementRepository
	Chats         domain.ChatRepository
	ChatEvents    domain.ChatEvents
	Notifications domain.NotificationRepository
	Replies       domain.ReviewReplyRepository
	PhotoUsage    ReviewPhotoUsage
	PhotoFiles    ReviewPhotoCleaner
	News          domain.ShopNewsRepository
}

// WithContentModeration enables the report queue and content removal.
func (u *AdminUsecase) WithContentModeration(moderation ContentModeration) *AdminUsecase {
	u.moderation = moderation
	return u
}

// ReportQueue lists reported items with the filter status (open by default),
// most reported first, each with its current content and product name.
func (u *AdminUsecase) ReportQueue(
	ctx context.Context,
	filter model.ReportQueueFilter,
	page model.PageRequest,
) ([]model.ReportedContent, model.PageMeta, error) {
	if filter.Status == "" {
		filter.Status = model.ReportStatusOpen
	}
	switch filter.Status {
	case model.ReportStatusOpen, model.ReportStatusDismissed, model.ReportStatusActioned:
	default:
		return nil, model.PageMeta{}, domain.ErrInvalidAdminQuery
	}
	if filter.TargetType != "" && !model.ValidReportTarget(filter.TargetType) {
		return nil, model.PageMeta{}, domain.ErrInvalidAdminQuery
	}
	groups, meta, err := u.moderation.Reports.Queue(ctx, filter, page)
	if err != nil {
		return nil, meta, err
	}
	productIDs := make([]model.ID, 0, len(groups))
	for _, group := range groups {
		productIDs = append(productIDs, group.ProductID)
	}
	products, err := u.products.FindByIDs(ctx, productIDs)
	if err != nil {
		return nil, meta, err
	}
	names := make(map[model.ID]string, len(products))
	for _, product := range products {
		names[product.ID] = product.Name
	}
	rows := make([]model.ReportedContent, 0, len(groups))
	for _, group := range groups {
		row := model.ReportedContent{
			TargetType: group.TargetType, TargetID: group.TargetID,
			ProductID: group.ProductID, ProductName: names[group.ProductID],
			Photos: []model.ReviewPhoto{}, Status: filter.Status,
			ReportCount: group.Count, Reasons: group.Reasons, Notes: group.Notes,
			FirstReportedAt: group.FirstReportedAt, LastReportedAt: group.LastReportedAt,
		}
		if err := u.fillReportedContent(ctx, &row); err != nil {
			return nil, meta, err
		}
		rows = append(rows, row)
	}
	return rows, meta, nil
}

func (u *AdminUsecase) fillReportedContent(ctx context.Context, row *model.ReportedContent) error {
	if row.TargetType == model.ReportTargetChatMessage {
		return u.fillReportedChatMessage(ctx, row)
	}
	if row.TargetType == model.ReportTargetShopNews {
		news, err := u.moderation.News.FindByID(ctx, row.TargetID)
		if err != nil {
			return err
		}
		if news == nil || news.RemovedAt != nil {
			row.ContentMissing = true
			return nil
		}
		row.AuthorName, row.Text = news.SellerName, news.Text
		return nil
	}
	if row.TargetType == model.ReportTargetReview {
		review, err := u.moderation.Reviews.FindReview(ctx, row.TargetID)
		if err != nil {
			return err
		}
		if review == nil {
			row.ContentMissing = true
			return nil
		}
		row.AuthorName, row.Title, row.Rating, row.Text = review.CustomerName, review.Title, review.Rating, review.Body
		row.Answer = review.SellerReply
		if review.Photos != nil {
			row.Photos = review.Photos
		}
		return nil
	}
	question, err := u.questions.FindByID(ctx, row.TargetID)
	if err != nil {
		return err
	}
	if question == nil {
		row.ContentMissing = true
		return nil
	}
	row.AuthorName, row.Text, row.Answer = question.CustomerName, question.Question, question.Answer
	return nil
}

// fillReportedChatMessage shows the reported message only, never the rest
// of the private conversation.
func (u *AdminUsecase) fillReportedChatMessage(ctx context.Context, row *model.ReportedContent) error {
	if u.moderation.Chats == nil {
		row.ContentMissing = true
		return nil
	}
	message, err := u.moderation.Chats.FindMessage(ctx, row.TargetID)
	if err != nil {
		return err
	}
	if message == nil || message.Removed {
		row.ContentMissing = true
		return nil
	}
	conversation, err := u.moderation.Chats.FindConversation(ctx, message.ConversationID)
	if err != nil {
		return err
	}
	if conversation == nil {
		row.ContentMissing = true
		return nil
	}
	row.ConversationID, row.Text = conversation.ID, message.Body
	if message.Photo != nil {
		row.Photos = []model.ReviewPhoto{*message.Photo}
	}
	row.AuthorName = conversation.CustomerName
	if message.SenderSide == model.ChatSideSeller {
		row.AuthorName = conversation.ShopName
	}
	return nil
}

// RemoveChatMessageAs empties a reported chat message, closes its reports as
// actioned and tells the author, in one audited transaction.
func (u *AdminUsecase) RemoveChatMessageAs(
	ctx context.Context,
	actor model.AdminActor,
	messageID model.ID,
	reason string,
) error {
	reason, err := removalReason(reason)
	if err != nil {
		return err
	}
	if u.moderation.Chats == nil {
		return domain.ErrNotFound
	}
	message, err := u.moderation.Chats.FindMessage(ctx, messageID)
	if err != nil {
		return err
	}
	if message == nil || message.Removed {
		return domain.ErrNotFound
	}
	conversation, err := u.moderation.Chats.FindConversation(ctx, message.ConversationID)
	if err != nil {
		return err
	}
	if conversation == nil {
		return domain.ErrNotFound
	}
	err = u.auditMutation(
		ctx, actor, "chat_message.removed", model.ReportTargetChatMessage, messageID,
		map[string]string{
			"conversation_id": conversation.ID.Hex(), "sender_side": message.SenderSide, "reason": reason,
		},
		func(writeCtx context.Context) error {
			removed, err := u.moderation.Chats.RemoveMessage(writeCtx, messageID)
			if err != nil {
				return err
			}
			if !removed {
				return domain.ErrNotFound
			}
			if u.moderation.Reports != nil {
				if _, err := u.moderation.Reports.Resolve(writeCtx, model.ReportTargetChatMessage, messageID,
					model.ReportStatusActioned, actor.ID, time.Now().UTC()); err != nil {
					return err
				}
			}
			return u.notifyChatMessageRemoved(writeCtx, message, conversation, reason)
		},
	)
	if err == nil && message.Photo != nil && u.moderation.PhotoFiles != nil {
		u.moderation.PhotoFiles.DeletePrivatePhotos(ctx, []string{message.Photo.URL})
	}
	if err == nil && u.moderation.ChatEvents != nil {
		// Open chats replace the message with the removed placeholder.
		u.moderation.ChatEvents.Publish(ctx, conversation.ID)
	}
	return err
}

func (u *AdminUsecase) notifyChatMessageRemoved(
	ctx context.Context,
	message *model.ChatMessage,
	conversation *model.Conversation,
	reason string,
) error {
	if u.moderation.Notifications == nil {
		return nil
	}
	author, err := u.users.FindByID(ctx, message.SenderID)
	if err != nil {
		return err
	}
	if author == nil || author.DeletedAt != nil {
		return nil
	}
	with := conversation.ShopName
	if message.SenderSide == model.ChatSideSeller {
		with = conversation.CustomerName
	}
	return u.moderation.Notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: message.SenderID,
		Type:   model.NotificationTypeContentRemoved,
		Title:  model.RemovedTitle(model.RemovedChatMessage),
		Body:   fmt.Sprintf("In your chat with %s, removed for %s.", with, model.ReportReasonLabel(reason)),
		Data: map[string]string{
			"conversation_id": conversation.ID.Hex(), "side": message.SenderSide, "reason": reason,
			"target_type": model.ReportTargetChatMessage, "removed": model.RemovedChatMessage,
		},
	}})
}

// RemoveShopNewsAs takes a shop's message off its page and out of its
// followers' inboxes, closes its reports as actioned and tells the shop.
func (u *AdminUsecase) RemoveShopNewsAs(
	ctx context.Context, actor model.AdminActor, newsID model.ID, reason string,
) error {
	reason, err := removalReason(reason)
	if err != nil {
		return err
	}
	news, err := u.moderation.News.FindByID(ctx, newsID)
	if err != nil {
		return err
	}
	if news == nil {
		return domain.ErrNotFound
	}
	err = u.auditMutation(ctx, actor, "shop_news.removed", model.ReportTargetShopNews, newsID,
		map[string]string{"seller_id": news.SellerID.Hex(), "reason": reason},
		func(writeCtx context.Context) error {
			now := time.Now().UTC()
			removed, err := u.moderation.News.Remove(writeCtx, newsID, now)
			if err != nil {
				return err
			}
			if !removed {
				return domain.ErrNotFound
			}
			if _, err := u.moderation.Reports.Resolve(writeCtx, model.ReportTargetShopNews, newsID,
				model.ReportStatusActioned, actor.ID, now); err != nil {
				return err
			}
			return u.moderation.Notifications.CreateMany(writeCtx, []model.AppNotification{{
				UserID: news.SellerID, Type: model.NotificationTypeContentRemoved,
				Title: model.RemovedTitle(model.RemovedShopNews),
				Body:  fmt.Sprintf("%q, removed for %s.", news.Text, model.ReportReasonLabel(reason)),
				Data: map[string]string{
					"reason": reason, "target_type": model.ReportTargetShopNews, "removed": model.RemovedShopNews,
				},
			}})
		})
	if err != nil {
		return err
	}
	return u.moderation.News.DeleteNotifications(ctx, newsID)
}

// DismissReportsAs closes an item's open reports without changing the item
// and records it in the admin audit log.
func (u *AdminUsecase) DismissReportsAs(
	ctx context.Context,
	actor model.AdminActor,
	targetType string,
	targetID model.ID,
) error {
	if !model.ValidReportTarget(targetType) {
		return domain.ErrInvalidReport
	}
	return u.auditMutation(
		ctx, actor, "content_report.dismissed", targetType, targetID, nil,
		func(writeCtx context.Context) error {
			closed, err := u.moderation.Reports.Resolve(
				writeCtx, targetType, targetID, model.ReportStatusDismissed, actor.ID, time.Now().UTC(),
			)
			if err != nil {
				return err
			}
			if closed == 0 {
				return domain.ErrNotFound
			}
			return nil
		},
	)
}

// RemoveReviewAs deletes a review, updates the product rating, closes the
// review's reports as actioned and tells the author why. Photo files no
// other review shows are deleted afterwards.
func (u *AdminUsecase) RemoveReviewAs(
	ctx context.Context,
	actor model.AdminActor,
	reviewID model.ID,
	reason string,
) error {
	reason, err := removalReason(reason)
	if err != nil {
		return err
	}
	review, err := u.moderation.Reviews.FindReview(ctx, reviewID)
	if err != nil {
		return err
	}
	if review == nil {
		return domain.ErrNotFound
	}
	err = u.auditMutation(
		ctx, actor, "review.deleted", "review", reviewID,
		map[string]string{
			"product_id": review.ProductID.Hex(), "rating": fmt.Sprint(review.Rating),
			"title": review.Title, "reason": reason,
		},
		func(writeCtx context.Context) error {
			deleted, err := u.moderation.Reviews.DeleteReview(writeCtx, reviewID)
			if err != nil {
				return err
			}
			if !deleted {
				return domain.ErrNotFound
			}
			summary, err := u.moderation.Reviews.ReviewSummary(writeCtx, review.ProductID)
			if err != nil {
				return err
			}
			if err := u.products.UpdateRating(writeCtx, review.ProductID, summary); err != nil {
				return err
			}
			return u.closeAndNotify(writeCtx, actor, model.ReportTargetReview, reviewID,
				review.CustomerID, review.ProductID, model.RemovedReview, reason)
		},
	)
	if err != nil {
		return err
	}
	urls := make([]string, 0, len(review.Photos))
	for _, photo := range review.Photos {
		urls = append(urls, photo.URL)
	}
	u.deleteUnusedReviewPhotos(ctx, urls)
	return nil
}

// RemoveReviewPhotoAs takes one photo off a review, closes the review's
// reports as actioned and tells the author. The file is deleted afterwards
// unless another review shows it.
func (u *AdminUsecase) RemoveReviewPhotoAs(
	ctx context.Context,
	actor model.AdminActor,
	reviewID model.ID,
	url, reason string,
) error {
	reason, err := removalReason(reason)
	if err != nil {
		return err
	}
	review, err := u.moderation.Reviews.FindReview(ctx, reviewID)
	if err != nil {
		return err
	}
	if review == nil || !reviewShows(review, url) {
		return domain.ErrNotFound
	}
	err = u.auditMutation(
		ctx, actor, "review.photo_removed", "review", reviewID,
		map[string]string{"product_id": review.ProductID.Hex(), "photo": url, "reason": reason},
		func(writeCtx context.Context) error {
			removed, err := u.moderation.Reviews.RemoveReviewPhoto(writeCtx, reviewID, url)
			if err != nil {
				return err
			}
			if !removed {
				return domain.ErrNotFound
			}
			return u.closeAndNotify(writeCtx, actor, model.ReportTargetReview, reviewID,
				review.CustomerID, review.ProductID, model.RemovedReviewPhoto, reason)
		},
	)
	if err != nil {
		return err
	}
	u.deleteUnusedReviewPhotos(ctx, []string{url})
	return nil
}

// RemoveReviewReplyAs takes the seller's reply off a review, closes the
// review's reports as actioned and tells the seller. The review stays.
func (u *AdminUsecase) RemoveReviewReplyAs(
	ctx context.Context,
	actor model.AdminActor,
	reviewID model.ID,
	reason string,
) error {
	reason, err := removalReason(reason)
	if err != nil {
		return err
	}
	review, err := u.moderation.Reviews.FindReview(ctx, reviewID)
	if err != nil {
		return err
	}
	if review == nil || review.SellerReply == "" {
		return domain.ErrNotFound
	}
	return u.auditMutation(
		ctx, actor, "review.reply_removed", "review", reviewID,
		map[string]string{"product_id": review.ProductID.Hex(), "reply": review.SellerReply, "reason": reason},
		func(writeCtx context.Context) error {
			removed, err := u.moderation.Replies.RemoveReply(writeCtx, reviewID)
			if err != nil {
				return err
			}
			if !removed {
				return domain.ErrNotFound
			}
			return u.closeAndNotify(writeCtx, actor, model.ReportTargetReview, reviewID,
				review.SellerID, review.ProductID, model.RemovedReviewReply, reason)
		},
	)
}

// removalReason defaults an empty reason to "other" and rejects unknown ones.
func removalReason(reason string) (string, error) {
	if reason == "" {
		return model.ReportReasonOther, nil
	}
	if !model.ValidReportReason(reason) {
		return "", domain.ErrInvalidReport
	}
	return reason, nil
}

func reviewShows(review *model.Review, url string) bool {
	for _, photo := range review.Photos {
		if photo.URL == url {
			return true
		}
	}
	return false
}

// closeAndNotify marks the item's open reports actioned and writes the
// author's in-app notification, inside the removal's transaction. Authors
// whose account is gone are not notified.
func (u *AdminUsecase) closeAndNotify(
	ctx context.Context,
	actor model.AdminActor,
	targetType string,
	targetID, authorID, productID model.ID,
	removed, reason string,
) error {
	if u.moderation.Reports != nil {
		if _, err := u.moderation.Reports.Resolve(
			ctx, targetType, targetID, model.ReportStatusActioned, actor.ID, time.Now().UTC(),
		); err != nil {
			return err
		}
	}
	if u.moderation.Notifications == nil {
		return nil
	}
	author, err := u.users.FindByID(ctx, authorID)
	if err != nil {
		return err
	}
	if author == nil || author.DeletedAt != nil {
		return nil
	}
	productName := "a product"
	if product, err := u.products.FindByID(ctx, productID); err != nil {
		return err
	} else if product != nil {
		productName = fmt.Sprintf("%q", product.Name)
	}
	return u.moderation.Notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: authorID,
		Type:   model.NotificationTypeContentRemoved,
		Title:  model.RemovedTitle(removed),
		Body:   fmt.Sprintf("On %s, removed for %s.", productName, model.ReportReasonLabel(reason)),
		Data: map[string]string{
			"product_id": productID.Hex(), "reason": reason, "target_type": targetType, "removed": removed,
		},
	}})
}

// deleteUnusedReviewPhotos removes files no review shows any more. The
// removal is committed, so a failure is logged, not returned.
func (u *AdminUsecase) deleteUnusedReviewPhotos(ctx context.Context, urls []string) {
	if u.moderation.PhotoFiles == nil || u.moderation.PhotoUsage == nil || len(urls) == 0 {
		return
	}
	inUse, err := u.moderation.PhotoUsage.ReviewPhotosInUse(ctx, urls)
	if err != nil {
		slog.WarnContext(ctx, "removed review photos kept: usage check failed", "error", err)
		return
	}
	unused := make([]string, 0, len(urls))
	for _, url := range urls {
		if !inUse[url] {
			unused = append(unused, url)
		}
	}
	u.moderation.PhotoFiles.DeleteReviewPhotos(ctx, unused)
}
