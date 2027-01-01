package usecase

import (
	"context"
	"strings"
	"time"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// chatUsers reads the customer and the shop's seller account.
type chatUsers interface {
	FindByID(ctx context.Context, id model.ID) (*model.User, error)
}

// chatProducts checks a product a message points at.
type chatProducts interface {
	FindByID(ctx context.Context, id model.ID) (*model.Product, error)
}

// ChatUsecase is private messaging between a customer and a shop. Only the
// customer can start a conversation (from a product or the shop page); both
// sides can then write. A notification goes to the other side when their
// unread count goes from zero, so a busy chat is one notification, not one
// per message.
type ChatUsecase struct {
	chats         domain.ChatRepository
	users         chatUsers
	products      chatProducts
	notifications domain.NotificationRepository
	tx            domain.TransactionManager
	events        domain.ChatEvents
	photos        privatePhotos
	autoReply     *ChatAutoReplyUsecase
	now           func() time.Time
}

// privatePhotos stores the photos of chats and returns.
type privatePhotos interface {
	UploadPrivatePhoto(ctx context.Context, purpose string, data []byte) (*model.ReviewPhoto, error)
	DeletePrivatePhotos(ctx context.Context, urls []string)
}

// WithPhotos lets both sides send photos; without it they are refused.
func (u *ChatUsecase) WithPhotos(photos privatePhotos) *ChatUsecase {
	u.photos = photos
	return u
}

// WithEvents lets open chats hear about changes as they happen.
func (u *ChatUsecase) WithEvents(events domain.ChatEvents) *ChatUsecase {
	u.events = events
	return u
}

func (u *ChatUsecase) publish(ctx context.Context, conversationID model.ID) {
	if u.events != nil {
		u.events.Publish(ctx, conversationID)
	}
}

// Watch subscribes a participant to the conversation's change events;
// anyone else gets ErrNotFound, as for reading it.
func (u *ChatUsecase) Watch(
	ctx context.Context,
	userID, conversationID model.ID,
) (<-chan struct{}, func(), error) {
	if _, _, err := u.participant(ctx, userID, conversationID); err != nil {
		return nil, nil, err
	}
	if u.events == nil {
		return nil, nil, domain.ErrNotFound
	}
	events, stop := u.events.Subscribe(ctx, conversationID)
	return events, stop, nil
}

func NewChatUsecase(
	chats domain.ChatRepository,
	users chatUsers,
	products chatProducts,
	notifications domain.NotificationRepository,
	tx domain.TransactionManager,
) *ChatUsecase {
	return &ChatUsecase{
		chats: chats, users: users, products: products,
		notifications: notifications, tx: tx,
		now: func() time.Time { return time.Now().UTC() },
	}
}

// Start opens (or reuses) the customer's conversation with a shop and posts
// the first message. The shop must be an approved, active seller.
func (u *ChatUsecase) Start(
	ctx context.Context,
	customerID model.ID,
	req model.StartConversationRequest,
) (*model.Conversation, *model.ChatMessage, error) {
	body, err := chatBody(req.Body)
	if err != nil {
		return nil, nil, err
	}
	sellerID, err := model.IDFromHex(strings.TrimSpace(req.SellerID))
	if err != nil {
		return nil, nil, domain.ErrNotFound
	}
	if sellerID == customerID {
		return nil, nil, domain.ErrOwnShopChat
	}
	productID, err := u.productFor(ctx, req.ProductID, sellerID)
	if err != nil {
		return nil, nil, err
	}
	seller, err := u.users.FindByID(ctx, sellerID)
	if err != nil {
		return nil, nil, err
	}
	if seller == nil || seller.Banned || seller.SellerStatus != "approved" {
		return nil, nil, domain.ErrNotFound
	}
	customer, err := u.users.FindByID(ctx, customerID)
	if err != nil {
		return nil, nil, err
	}
	if customer == nil {
		return nil, nil, domain.ErrNotFound
	}
	shopName := strings.TrimSpace(seller.ShopName)
	if shopName == "" {
		shopName = strings.TrimSpace(seller.Name + " " + seller.Lastname)
	}
	conversation, err := u.chats.OpenConversation(ctx, &model.Conversation{
		CustomerID: customerID, CustomerName: strings.TrimSpace(customer.Name + " " + customer.Lastname),
		SellerID: sellerID, ShopName: shopName,
	})
	if err != nil {
		return nil, nil, err
	}
	if conversation.BlockedBy != "" {
		return nil, nil, domain.ErrChatBlocked
	}
	message, err := u.post(ctx, conversation, &model.ChatMessage{
		SenderID: customerID, SenderSide: model.ChatSideCustomer, Body: body, ProductID: productID,
	})
	if err != nil {
		return nil, nil, err
	}
	return conversation, message, nil
}

// Send posts a message to a conversation the user takes part in. Another
// user's conversation is reported as not found.
func (u *ChatUsecase) Send(
	ctx context.Context,
	userID, conversationID model.ID,
	req model.ChatMessageRequest,
) (*model.ChatMessage, error) {
	body, err := chatBody(req.Body)
	if err != nil {
		return nil, err
	}
	conversation, side, err := u.participant(ctx, userID, conversationID)
	if err != nil {
		return nil, err
	}
	if conversation.BlockedBy != "" {
		return nil, domain.ErrChatBlocked
	}
	productID, err := u.productFor(ctx, req.ProductID, conversation.SellerID)
	if err != nil {
		return nil, err
	}
	return u.post(ctx, conversation, &model.ChatMessage{
		SenderID: userID, SenderSide: side, Body: body, ProductID: productID,
	})
}

// SendPhoto posts a photo, with a text if there is one. Upload and message
// are one step, so no file waits for a message that never comes.
func (u *ChatUsecase) SendPhoto(
	ctx context.Context,
	userID, conversationID model.ID,
	data []byte,
	text string,
) (*model.ChatMessage, error) {
	body := strings.TrimSpace(text)
	if u.photos == nil || utf8.RuneCountInString(body) > model.ChatMessageMaxLength {
		return nil, domain.ErrInvalidChatMessage
	}
	conversation, side, err := u.participant(ctx, userID, conversationID)
	if err != nil {
		return nil, err
	}
	if conversation.BlockedBy != "" {
		return nil, domain.ErrChatBlocked
	}
	photo, err := u.photos.UploadPrivatePhoto(ctx, model.ImagePurposeChat, data)
	if err != nil {
		return nil, err
	}
	message, err := u.post(ctx, conversation, &model.ChatMessage{
		SenderID: userID, SenderSide: side, Body: body, Photo: photo,
	})
	if err != nil {
		u.photos.DeletePrivatePhotos(context.WithoutCancel(ctx), []string{photo.URL})
		return nil, err
	}
	return message, nil
}

// Messages returns a page of the conversation's messages, oldest first, and
// marks the conversation read for the user.
func (u *ChatUsecase) Messages(
	ctx context.Context,
	userID, conversationID model.ID,
	before *model.ID,
	limit int,
) (*model.ChatMessagePage, error) {
	conversation, side, err := u.participant(ctx, userID, conversationID)
	if err != nil {
		return nil, err
	}
	if limit < 1 || limit > 100 {
		limit = 50
	}
	messages, hasBefore, err := u.chats.PageMessages(ctx, conversationID, before, limit)
	if err != nil {
		return nil, err
	}
	if before == nil {
		if err := u.chats.MarkRead(ctx, conversationID, side); err != nil {
			return nil, err
		}
	}
	return &model.ChatMessagePage{Items: messages, HasBefore: hasBefore, BlockedBy: conversation.BlockedBy}, nil
}

// Conversations lists the user's conversations as a customer, or as a shop
// when side is seller.
func (u *ChatUsecase) Conversations(
	ctx context.Context,
	userID model.ID,
	side string,
	page model.PageRequest,
) (*model.ConversationPage, error) {
	items, meta, err := u.chats.PageConversations(ctx, side, userID, page)
	if err != nil {
		return nil, err
	}
	return &model.ConversationPage{Items: items, Meta: meta}, nil
}

// Block stops both sides writing in a conversation the user takes part in,
// until the same side unblocks it. Blocking a blocked conversation changes
// nothing.
func (u *ChatUsecase) Block(ctx context.Context, userID, conversationID model.ID) (*model.Conversation, error) {
	conversation, side, err := u.participant(ctx, userID, conversationID)
	if err != nil {
		return nil, err
	}
	if conversation.BlockedBy == "" {
		if _, err := u.chats.Block(ctx, conversationID, side); err != nil {
			return nil, err
		}
		u.publish(ctx, conversationID)
	}
	return u.reload(ctx, conversationID)
}

// Unblock lifts the user's side's block. A block the other side placed
// stays (ErrChatBlocked); an unblocked conversation is unchanged.
func (u *ChatUsecase) Unblock(ctx context.Context, userID, conversationID model.ID) (*model.Conversation, error) {
	conversation, side, err := u.participant(ctx, userID, conversationID)
	if err != nil {
		return nil, err
	}
	switch conversation.BlockedBy {
	case "":
		return conversation, nil
	case side:
		if _, err := u.chats.Unblock(ctx, conversationID, side); err != nil {
			return nil, err
		}
		u.publish(ctx, conversationID)
	default:
		return nil, domain.ErrChatBlocked
	}
	return u.reload(ctx, conversationID)
}

func (u *ChatUsecase) reload(ctx context.Context, conversationID model.ID) (*model.Conversation, error) {
	conversation, err := u.chats.FindConversation(ctx, conversationID)
	if err != nil {
		return nil, err
	}
	if conversation == nil {
		return nil, domain.ErrNotFound
	}
	return conversation, nil
}

// Unread counts unread messages for a customer or a shop.
func (u *ChatUsecase) Unread(ctx context.Context, userID model.ID, side string) (int, error) {
	return u.chats.UnreadTotal(ctx, side, userID)
}

func (u *ChatUsecase) participant(
	ctx context.Context,
	userID, conversationID model.ID,
) (*model.Conversation, string, error) {
	conversation, err := u.chats.FindConversation(ctx, conversationID)
	if err != nil {
		return nil, "", err
	}
	switch {
	case conversation == nil:
		return nil, "", domain.ErrNotFound
	case conversation.CustomerID == userID:
		return conversation, model.ChatSideCustomer, nil
	case conversation.SellerID == userID:
		return conversation, model.ChatSideSeller, nil
	default:
		return nil, "", domain.ErrNotFound
	}
}

// productFor checks an optional product reference: it must be one of the
// shop's products.
func (u *ChatUsecase) productFor(ctx context.Context, raw string, sellerID model.ID) (*model.ID, error) {
	raw = strings.TrimSpace(raw)
	if raw == "" {
		return nil, nil
	}
	id, err := model.IDFromHex(raw)
	if err != nil {
		return nil, domain.ErrNotFound
	}
	product, err := u.products.FindByID(ctx, id)
	if err != nil {
		return nil, err
	}
	if product == nil || product.Hidden || product.SellerID != sellerID {
		return nil, domain.ErrNotFound
	}
	return &id, nil
}

func (u *ChatUsecase) post(
	ctx context.Context,
	conversation *model.Conversation,
	message *model.ChatMessage,
) (*model.ChatMessage, error) {
	message.ConversationID, message.CreatedAt = conversation.ID, u.now()
	var unread int
	err := u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		var err error
		unread, err = u.chats.AddMessage(txCtx, message, chatPreview(message.Body))
		return err
	})
	if err != nil {
		return nil, err
	}
	u.publish(ctx, conversation.ID)
	if unread == 1 {
		u.notifyRecipient(ctx, conversation, message)
	}
	if message.SenderSide == model.ChatSideCustomer {
		u.answerWhileAway(ctx, conversation)
	}
	return message, nil
}

// notifyRecipient is best effort: the message is stored either way.
func (u *ChatUsecase) notifyRecipient(ctx context.Context, conversation *model.Conversation, message *model.ChatMessage) {
	// "side" tells the app which inbox opens the conversation for the
	// recipient: their shop inbox or their own chats.
	recipient, recipientSide, from := conversation.SellerID, model.ChatSideSeller, conversation.CustomerName
	if message.SenderSide == model.ChatSideSeller {
		recipient, recipientSide, from = conversation.CustomerID, model.ChatSideCustomer, conversation.ShopName
	}
	data := map[string]string{
		"conversation_id": conversation.ID.Hex(),
		"side":            recipientSide,
		// The app words the title in the user's language from this.
		"from": from,
	}
	preview := chatPreview(message.Body)
	if preview == "" {
		// A photo without a text; the app says so in the user's language.
		preview, data["photo"] = "Sent a photo", "true"
	}
	_ = u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: recipient,
		Type:   model.NotificationTypeChatMessage,
		Title:  "New message from " + from,
		Body:   preview,
		Data:   data,
	}})
}

func chatBody(raw string) (string, error) {
	body := strings.TrimSpace(raw)
	if body == "" || utf8.RuneCountInString(body) > model.ChatMessageMaxLength {
		return "", domain.ErrInvalidChatMessage
	}
	return body, nil
}

func chatPreview(body string) string {
	if utf8.RuneCountInString(body) <= model.ChatPreviewLength {
		return body
	}
	return string([]rune(body)[:model.ChatPreviewLength-1]) + "…"
}
