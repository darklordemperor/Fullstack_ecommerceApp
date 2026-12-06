package usecase

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestAskingAProductQuestion(t *testing.T) {
	seller, customer := model.NewID(), model.NewID()
	product := &model.Product{ID: model.NewID(), SellerID: seller, Name: "Headphones"}
	questions := newProductQuestionFake()
	notifications := &notificationFake{}
	u := NewProductQuestionUsecase(
		questions,
		questionProductsFake{product.ID: product},
		questionUsersFake{customer: {ID: customer, Name: "Ada", Lastname: "Lovelace"}, seller: {ID: seller, Name: "Shop"}},
		notifications,
	)

	asked, err := u.Ask(t.Context(), customer, product.ID, model.ProductQuestionRequest{Question: "  Does it fold for travel?  "})
	if err != nil {
		t.Fatalf("ask: %v", err)
	}
	if asked.Question != "Does it fold for travel?" || asked.CustomerName != "Ada Lovelace" ||
		asked.SellerID != seller || asked.Answer != "" {
		t.Fatalf("asked question = %+v", asked)
	}
	if len(notifications.created) != 1 || notifications.created[0].UserID != seller ||
		notifications.created[0].Type != model.NotificationTypeProductQuestion ||
		notifications.created[0].Data["product_id"] != product.ID.Hex() {
		t.Fatalf("seller notification = %+v", notifications.created)
	}

	for _, tt := range []struct {
		name     string
		asker    model.ID
		product  model.ID
		question string
		want     error
	}{
		{"too short", customer, product.ID, "Size?", domain.ErrInvalidQuestion},
		{"too long", customer, product.ID, strings.Repeat("a", model.ProductQuestionMaxLength+1), domain.ErrInvalidQuestion},
		{"own product", seller, product.ID, "Is this product any good?", domain.ErrOwnProductQuestion},
		{"missing product", customer, model.NewID(), "Is this product any good?", domain.ErrNotFound},
	} {
		t.Run(tt.name, func(t *testing.T) {
			_, err := u.Ask(t.Context(), tt.asker, tt.product, model.ProductQuestionRequest{Question: tt.question})
			if !errors.Is(err, tt.want) {
				t.Fatalf("ask error = %v, want %v", err, tt.want)
			}
		})
	}

	for i := 1; i < model.MaxOpenQuestionsPerProduct; i++ {
		if _, err := u.Ask(t.Context(), customer, product.ID, model.ProductQuestionRequest{Question: "Another question here?"}); err != nil {
			t.Fatalf("open question %d: %v", i+1, err)
		}
	}
	if _, err := u.Ask(t.Context(), customer, product.ID, model.ProductQuestionRequest{Question: "One question too many?"}); !errors.Is(err, domain.ErrTooManyOpenQuestions) {
		t.Fatalf("over the open-question cap error = %v", err)
	}
}

func TestAnsweringAProductQuestion(t *testing.T) {
	seller, otherSeller, customer := model.NewID(), model.NewID(), model.NewID()
	product := &model.Product{ID: model.NewID(), SellerID: seller, Name: "Headphones"}
	questions := newProductQuestionFake()
	notifications := &notificationFake{}
	u := NewProductQuestionUsecase(
		questions,
		questionProductsFake{product.ID: product},
		questionUsersFake{customer: {ID: customer, Name: "Ada"}},
		notifications,
	)
	asked, err := u.Ask(t.Context(), customer, product.ID, model.ProductQuestionRequest{Question: "Does it fold for travel?"})
	if err != nil {
		t.Fatalf("ask: %v", err)
	}
	notifications.created = nil

	if _, err := u.Answer(t.Context(), otherSeller, asked.ID, model.ProductAnswerRequest{Answer: "Yes, it folds."}); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("another seller answering error = %v", err)
	}
	if _, err := u.Answer(t.Context(), seller, asked.ID, model.ProductAnswerRequest{Answer: "Y"}); !errors.Is(err, domain.ErrInvalidQuestion) {
		t.Fatalf("too short answer error = %v", err)
	}
	answered, err := u.Answer(t.Context(), seller, asked.ID, model.ProductAnswerRequest{Answer: " Yes, it folds flat. "})
	if err != nil || answered.Answer != "Yes, it folds flat." || answered.AnsweredAt == nil {
		t.Fatalf("answer = %+v, %v", answered, err)
	}
	if len(notifications.created) != 1 || notifications.created[0].UserID != customer ||
		notifications.created[0].Type != model.NotificationTypeQuestionAnswered ||
		notifications.created[0].Data["product_id"] != product.ID.Hex() {
		t.Fatalf("asker notification = %+v", notifications.created)
	}

	inbox, _, err := u.SellerInbox(t.Context(), seller, false, model.NewPageRequest(1, 20))
	if err != nil || len(inbox) != 1 || inbox[0].ProductName != "Headphones" {
		t.Fatalf("seller inbox = %+v, %v", inbox, err)
	}
}

type questionProductsFake map[model.ID]*model.Product

func (f questionProductsFake) FindByID(_ context.Context, id model.ID) (*model.Product, error) {
	return f[id], nil
}

func (f questionProductsFake) FindByIDs(_ context.Context, ids []model.ID) ([]model.Product, error) {
	products := []model.Product{}
	for _, id := range ids {
		if product := f[id]; product != nil {
			products = append(products, *product)
		}
	}
	return products, nil
}

type questionUsersFake map[model.ID]*model.User

func (f questionUsersFake) FindByID(_ context.Context, id model.ID) (*model.User, error) {
	return f[id], nil
}

type productQuestionFake struct {
	byID  map[model.ID]*model.ProductQuestion
	order []model.ID
}

func newProductQuestionFake() *productQuestionFake {
	return &productQuestionFake{byID: map[model.ID]*model.ProductQuestion{}}
}

func (f *productQuestionFake) Create(_ context.Context, question *model.ProductQuestion) error {
	question.ID = model.NewID()
	stored := *question
	f.byID[question.ID] = &stored
	f.order = append(f.order, question.ID)
	return nil
}

func (f *productQuestionFake) FindByID(_ context.Context, id model.ID) (*model.ProductQuestion, error) {
	if question := f.byID[id]; question != nil {
		copied := *question
		return &copied, nil
	}
	return nil, nil
}

func (f *productQuestionFake) CountOpenByAsker(_ context.Context, customerID, productID model.ID) (int64, error) {
	var open int64
	for _, question := range f.byID {
		if question.CustomerID == customerID && question.ProductID == productID && question.AnsweredAt == nil {
			open++
		}
	}
	return open, nil
}

func (f *productQuestionFake) list(keep func(*model.ProductQuestion) bool) []model.ProductQuestion {
	questions := []model.ProductQuestion{}
	for _, id := range f.order {
		if question := f.byID[id]; question != nil && keep(question) {
			questions = append(questions, *question)
		}
	}
	return questions
}

func (f *productQuestionFake) PageForProduct(
	_ context.Context, productID model.ID, page model.PageRequest,
) ([]model.ProductQuestion, model.PageMeta, error) {
	items := f.list(func(q *model.ProductQuestion) bool { return q.ProductID == productID })
	return items, model.NewPageMeta(page, int64(len(items))), nil
}

func (f *productQuestionFake) PageForSeller(
	_ context.Context, sellerID model.ID, unansweredOnly bool, page model.PageRequest,
) ([]model.ProductQuestion, model.PageMeta, error) {
	items := f.list(func(q *model.ProductQuestion) bool {
		return q.SellerID == sellerID && (!unansweredOnly || q.AnsweredAt == nil)
	})
	return items, model.NewPageMeta(page, int64(len(items))), nil
}

func (f *productQuestionFake) Answer(_ context.Context, id, sellerID model.ID, answer string, at time.Time) (bool, error) {
	question := f.byID[id]
	if question == nil || question.SellerID != sellerID {
		return false, nil
	}
	question.Answer, question.AnsweredAt, question.UpdatedAt = answer, &at, at
	return true, nil
}

func (f *productQuestionFake) PageAdmin(
	_ context.Context, _ string, page model.PageRequest,
) ([]model.ProductQuestion, model.PageMeta, error) {
	items := f.list(func(*model.ProductQuestion) bool { return true })
	return items, model.NewPageMeta(page, int64(len(items))), nil
}

func (f *productQuestionFake) Delete(_ context.Context, id model.ID) (bool, error) {
	_, found := f.byID[id]
	delete(f.byID, id)
	return found, nil
}
