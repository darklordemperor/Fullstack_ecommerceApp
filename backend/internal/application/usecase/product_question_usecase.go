package usecase

import (
	"context"
	"strings"
	"time"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// questionProducts is the product lookup product questions need.
type questionProducts interface {
	FindByID(ctx context.Context, id model.ID) (*model.Product, error)
	FindByIDs(ctx context.Context, ids []model.ID) ([]model.Product, error)
}

// questionUsers names the customer who asks.
type questionUsers interface {
	FindByID(ctx context.Context, id model.ID) (*model.User, error)
}

// ProductQuestionUsecase lets shoppers ask public questions about a product
// and the product's seller answer them. Admin removal is audited through
// AdminUsecase.DeleteQuestionAs.
type ProductQuestionUsecase struct {
	questions     domain.ProductQuestionRepository
	products      questionProducts
	users         questionUsers
	notifications domain.NotificationRepository
	now           func() time.Time
}

func NewProductQuestionUsecase(
	questions domain.ProductQuestionRepository,
	products questionProducts,
	users questionUsers,
	notifications domain.NotificationRepository,
) *ProductQuestionUsecase {
	return &ProductQuestionUsecase{
		questions:     questions,
		products:      products,
		users:         users,
		notifications: notifications,
		now:           func() time.Time { return time.Now().UTC() },
	}
}

// Ask posts a public question and notifies the product's seller.
func (u *ProductQuestionUsecase) Ask(
	ctx context.Context,
	customerID, productID model.ID,
	req model.ProductQuestionRequest,
) (*model.ProductQuestion, error) {
	text := strings.TrimSpace(req.Question)
	if !lengthWithin(text, model.ProductQuestionMinLength, model.ProductQuestionMaxLength) {
		return nil, domain.ErrInvalidQuestion
	}
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return nil, err
	}
	if product == nil || product.Hidden {
		return nil, domain.ErrNotFound
	}
	if product.SellerID == customerID {
		return nil, domain.ErrOwnProductQuestion
	}
	open, err := u.questions.CountOpenByAsker(ctx, customerID, productID)
	if err != nil {
		return nil, err
	}
	if open >= model.MaxOpenQuestionsPerProduct {
		return nil, domain.ErrTooManyOpenQuestions
	}
	customer, err := u.users.FindByID(ctx, customerID)
	if err != nil {
		return nil, err
	}
	if customer == nil {
		return nil, domain.ErrNotFound
	}
	now := u.now()
	question := &model.ProductQuestion{
		ProductID:    productID,
		SellerID:     product.SellerID,
		CustomerID:   customerID,
		CustomerName: strings.TrimSpace(customer.Name + " " + customer.Lastname),
		Question:     text,
		CreatedAt:    now,
		UpdatedAt:    now,
	}
	if err := u.questions.Create(ctx, question); err != nil {
		return nil, err
	}
	u.notify(ctx, model.AppNotification{
		UserID: product.SellerID,
		Type:   model.NotificationTypeProductQuestion,
		Title:  "New product question",
		Body:   product.Name + ": " + text,
		Data:   map[string]string{"product_id": productID.Hex(), "question_id": question.ID.Hex()},
	})
	return question, nil
}

// Answer sets (or replaces) the seller's answer and notifies the asker. A
// question on another seller's product is reported as not found.
func (u *ProductQuestionUsecase) Answer(
	ctx context.Context,
	sellerID, questionID model.ID,
	req model.ProductAnswerRequest,
) (*model.ProductQuestion, error) {
	text := strings.TrimSpace(req.Answer)
	if !lengthWithin(text, model.ProductAnswerMinLength, model.ProductAnswerMaxLength) {
		return nil, domain.ErrInvalidQuestion
	}
	answered, err := u.questions.Answer(ctx, questionID, sellerID, text, u.now())
	if err != nil {
		return nil, err
	}
	if !answered {
		return nil, domain.ErrNotFound
	}
	question, err := u.questions.FindByID(ctx, questionID)
	if err != nil {
		return nil, err
	}
	if question == nil {
		return nil, domain.ErrNotFound
	}
	u.notify(ctx, model.AppNotification{
		UserID: question.CustomerID,
		Type:   model.NotificationTypeQuestionAnswered,
		Title:  "Your question was answered",
		Body:   question.Question,
		Data:   map[string]string{"product_id": question.ProductID.Hex(), "question_id": question.ID.Hex()},
	})
	return question, nil
}

// ProductQuestions is the public list for a product, newest first.
func (u *ProductQuestionUsecase) ProductQuestions(
	ctx context.Context,
	productID model.ID,
	page model.PageRequest,
) ([]model.ProductQuestion, model.PageMeta, error) {
	return u.questions.PageForProduct(ctx, productID, page)
}

// SellerInbox lists questions on the seller's products, unanswered first.
func (u *ProductQuestionUsecase) SellerInbox(
	ctx context.Context,
	sellerID model.ID,
	unansweredOnly bool,
	page model.PageRequest,
) ([]model.ProductQuestionView, model.PageMeta, error) {
	questions, meta, err := u.questions.PageForSeller(ctx, sellerID, unansweredOnly, page)
	if err != nil {
		return nil, meta, err
	}
	views, err := u.withProductNames(ctx, questions)
	return views, meta, err
}

// AdminQuestions lists every question for moderation, newest first.
func (u *ProductQuestionUsecase) AdminQuestions(
	ctx context.Context,
	search string,
	page model.PageRequest,
) ([]model.ProductQuestionView, model.PageMeta, error) {
	questions, meta, err := u.questions.PageAdmin(ctx, search, page)
	if err != nil {
		return nil, meta, err
	}
	views, err := u.withProductNames(ctx, questions)
	return views, meta, err
}

func (u *ProductQuestionUsecase) withProductNames(
	ctx context.Context,
	questions []model.ProductQuestion,
) ([]model.ProductQuestionView, error) {
	ids := make([]model.ID, 0, len(questions))
	for _, question := range questions {
		ids = append(ids, question.ProductID)
	}
	products, err := u.products.FindByIDs(ctx, ids)
	if err != nil {
		return nil, err
	}
	names := make(map[model.ID]string, len(products))
	for _, product := range products {
		names[product.ID] = product.Name
	}
	views := make([]model.ProductQuestionView, 0, len(questions))
	for _, question := range questions {
		views = append(views, model.ProductQuestionView{ProductQuestion: question, ProductName: names[question.ProductID]})
	}
	return views, nil
}

// notify is best effort: a stored question or answer is not undone because
// the notification could not be written.
func (u *ProductQuestionUsecase) notify(ctx context.Context, notification model.AppNotification) {
	_ = u.notifications.CreateMany(ctx, []model.AppNotification{notification})
}

func lengthWithin(text string, minimum, maximum int) bool {
	length := utf8.RuneCountInString(text)
	return length >= minimum && length <= maximum
}
