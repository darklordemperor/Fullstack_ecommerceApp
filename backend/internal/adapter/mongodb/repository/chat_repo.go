package repository

import (
	"context"
	"errors"
	"slices"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.ChatRepository = (*ChatRepository)(nil)

type ChatRepository struct {
	conversations *mongo.Collection
	messages      *mongo.Collection
}

func NewChatRepository(db *mongo.Database) *ChatRepository {
	return &ChatRepository{
		conversations: db.Collection("conversations"),
		messages:      db.Collection("chat_messages"),
	}
}

// unreadField is the counter of the side that has not read the messages.
func unreadField(side string) string {
	if side == model.ChatSideSeller {
		return "seller_unread"
	}
	return "customer_unread"
}

func participantField(side string) string {
	if side == model.ChatSideSeller {
		return "seller_id"
	}
	return "customer_id"
}

func (r *ChatRepository) OpenConversation(
	ctx context.Context,
	draft *model.Conversation,
) (*model.Conversation, error) {
	now := time.Now().UTC()
	var conversation model.Conversation
	err := r.conversations.FindOneAndUpdate(
		ctx,
		bson.M{"customer_id": draft.CustomerID, "seller_id": draft.SellerID},
		bson.M{
			"$setOnInsert": bson.M{
				"_id": model.NewID(), "customer_name": draft.CustomerName,
				"shop_name": draft.ShopName, "last_message": "", "last_message_at": now,
				"customer_unread": 0, "seller_unread": 0, "created_at": now,
			},
			"$set": bson.M{"updated_at": now},
		},
		options.FindOneAndUpdate().SetUpsert(true).SetReturnDocument(options.After),
	).Decode(&conversation)
	if mongo.IsDuplicateKeyError(err) {
		// A concurrent first message created it; read the winner.
		err = r.conversations.FindOne(ctx, bson.M{
			"customer_id": draft.CustomerID, "seller_id": draft.SellerID,
		}).Decode(&conversation)
	}
	if err != nil {
		return nil, err
	}
	return &conversation, nil
}

func (r *ChatRepository) FindConversation(ctx context.Context, id model.ID) (*model.Conversation, error) {
	var conversation model.Conversation
	err := r.conversations.FindOne(ctx, bson.M{"_id": id}).Decode(&conversation)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &conversation, nil
}

func (r *ChatRepository) AddMessage(
	ctx context.Context,
	message *model.ChatMessage,
	preview string,
) (int, error) {
	message.ID = model.NewID()
	if _, err := r.messages.InsertOne(ctx, message); err != nil {
		return 0, err
	}
	recipient := model.ChatSideSeller
	if message.SenderSide == model.ChatSideSeller {
		recipient = model.ChatSideCustomer
	}
	var conversation model.Conversation
	err := r.conversations.FindOneAndUpdate(
		ctx,
		// A conversation blocked since the caller checked takes no message;
		// the caller's transaction then drops the inserted one.
		bson.M{"_id": message.ConversationID, "blocked_by": bson.M{"$in": bson.A{nil, ""}}},
		bson.M{
			"$set": bson.M{
				"last_message": preview, "last_photo": message.Photo != nil, "last_sender_side": message.SenderSide,
				"last_message_at": message.CreatedAt, "updated_at": message.CreatedAt,
			},
			"$inc": bson.M{unreadField(recipient): 1},
		},
		options.FindOneAndUpdate().SetReturnDocument(options.After),
	).Decode(&conversation)
	if errors.Is(err, mongo.ErrNoDocuments) {
		if existing, findErr := r.FindConversation(ctx, message.ConversationID); findErr != nil {
			return 0, findErr
		} else if existing != nil {
			return 0, domain.ErrChatBlocked
		}
		return 0, domain.ErrNotFound
	}
	if err != nil {
		return 0, err
	}
	if recipient == model.ChatSideSeller {
		return conversation.SellerUnread, nil
	}
	return conversation.CustomerUnread, nil
}

func (r *ChatRepository) AddAutomaticMessage(
	ctx context.Context,
	message *model.ChatMessage,
	since time.Time,
) (bool, error) {
	claimed, err := r.conversations.UpdateOne(ctx,
		bson.M{
			"_id": message.ConversationID, "blocked_by": bson.M{"$in": bson.A{nil, ""}},
			"auto_replied_at": bson.M{"$not": bson.M{"$gt": since}},
		},
		bson.M{"$set": bson.M{"auto_replied_at": message.CreatedAt}})
	if err != nil || claimed.ModifiedCount == 0 {
		return false, err
	}
	message.ID = model.NewID()
	_, err = r.messages.InsertOne(ctx, message)
	return err == nil, err
}

// FindMessage returns one message, or nil when there is none.
func (r *ChatRepository) FindMessage(ctx context.Context, id model.ID) (*model.ChatMessage, error) {
	var message model.ChatMessage
	err := r.messages.FindOne(ctx, bson.M{"_id": id}).Decode(&message)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &message, nil
}

// Block marks a conversation nobody blocked as blocked by side. False means
// it was already blocked (by either side).
func (r *ChatRepository) Block(ctx context.Context, conversationID model.ID, side string) (bool, error) {
	result, err := r.conversations.UpdateOne(ctx,
		bson.M{"_id": conversationID, "blocked_by": bson.M{"$in": bson.A{nil, ""}}},
		bson.M{"$set": bson.M{"blocked_by": side}})
	if err != nil {
		return false, err
	}
	return result.ModifiedCount == 1, nil
}

// Unblock lifts a block side placed. False means side had not blocked it.
func (r *ChatRepository) Unblock(ctx context.Context, conversationID model.ID, side string) (bool, error) {
	result, err := r.conversations.UpdateOne(ctx,
		bson.M{"_id": conversationID, "blocked_by": side},
		bson.M{"$unset": bson.M{"blocked_by": ""}})
	if err != nil {
		return false, err
	}
	return result.ModifiedCount == 1, nil
}

// RemoveMessage empties a message an admin removed and marks it removed;
// when it is the conversation's newest message the list preview is cleared
// too. False means there was no such message or it was already removed.
func (r *ChatRepository) RemoveMessage(ctx context.Context, id model.ID) (bool, error) {
	var message model.ChatMessage
	err := r.messages.FindOneAndUpdate(ctx,
		bson.M{"_id": id, "removed": bson.M{"$ne": true}},
		bson.M{"$set": bson.M{"removed": true, "body": ""}, "$unset": bson.M{"photo": ""}},
	).Decode(&message)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return false, nil
	}
	if err != nil {
		return false, err
	}
	var newest model.ChatMessage
	err = r.messages.FindOne(ctx,
		bson.M{"conversation_id": message.ConversationID},
		options.FindOne().SetSort(bson.D{{Key: "_id", Value: -1}}),
	).Decode(&newest)
	if err != nil {
		return false, err
	}
	if newest.ID == id {
		if _, err := r.conversations.UpdateOne(ctx,
			bson.M{"_id": message.ConversationID},
			bson.M{"$set": bson.M{"last_message": "", "last_photo": false}}); err != nil {
			return false, err
		}
	}
	return true, nil
}

func (r *ChatRepository) MarkRead(ctx context.Context, conversationID model.ID, side string) error {
	_, err := r.conversations.UpdateOne(ctx,
		bson.M{"_id": conversationID},
		bson.M{"$set": bson.M{unreadField(side): 0}})
	return err
}

func (r *ChatRepository) PageConversations(
	ctx context.Context,
	side string,
	userID model.ID,
	page model.PageRequest,
) ([]model.Conversation, model.PageMeta, error) {
	return findPage[model.Conversation](ctx, r.conversations,
		bson.M{participantField(side): userID},
		bson.D{{Key: "last_message_at", Value: -1}, {Key: "_id", Value: -1}}, page)
}

func (r *ChatRepository) PageMessages(
	ctx context.Context,
	conversationID model.ID,
	before *model.ID,
	limit int,
) ([]model.ChatMessage, bool, error) {
	filter := bson.M{"conversation_id": conversationID}
	if before != nil {
		filter["_id"] = bson.M{"$lt": *before}
	}
	cursor, err := r.messages.Find(ctx, filter, options.Find().
		SetSort(bson.D{{Key: "_id", Value: -1}}).
		SetLimit(int64(limit+1)))
	if err != nil {
		return nil, false, err
	}
	messages := []model.ChatMessage{}
	if err := cursor.All(ctx, &messages); err != nil {
		return nil, false, err
	}
	hasBefore := len(messages) > limit
	if hasBefore {
		messages = messages[:limit]
	}
	slices.Reverse(messages)
	return messages, hasBefore, nil
}

func (r *ChatRepository) UnreadTotal(ctx context.Context, side string, userID model.ID) (int, error) {
	field := unreadField(side)
	cursor, err := r.conversations.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: bson.M{participantField(side): userID, field: bson.M{"$gt": 0}}}},
		bson.D{{Key: "$group", Value: bson.M{"_id": nil, "total": bson.M{"$sum": "$" + field}}}},
	})
	if err != nil {
		return 0, err
	}
	var rows []struct {
		Total int `bson:"total"`
	}
	if err := cursor.All(ctx, &rows); err != nil {
		return 0, err
	}
	if len(rows) == 0 {
		return 0, nil
	}
	return rows[0].Total, nil
}
