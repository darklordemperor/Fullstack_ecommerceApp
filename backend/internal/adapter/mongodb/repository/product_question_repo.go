package repository

import (
	"context"
	"errors"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

var _ domain.ProductQuestionRepository = (*ProductQuestionRepository)(nil)

type ProductQuestionRepository struct {
	questions *mongo.Collection
}

func NewProductQuestionRepository(db *mongo.Database) *ProductQuestionRepository {
	return &ProductQuestionRepository{questions: db.Collection("product_questions")}
}

var newestQuestionsFirst = bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}

func (r *ProductQuestionRepository) Create(ctx context.Context, question *model.ProductQuestion) error {
	question.ID = model.NewID()
	_, err := r.questions.InsertOne(ctx, question)
	return err
}

func (r *ProductQuestionRepository) FindByID(ctx context.Context, id model.ID) (*model.ProductQuestion, error) {
	var question model.ProductQuestion
	err := r.questions.FindOne(ctx, bson.M{"_id": id}).Decode(&question)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &question, nil
}

func (r *ProductQuestionRepository) CountOpenByAsker(
	ctx context.Context,
	customerID, productID model.ID,
) (int64, error) {
	return r.questions.CountDocuments(ctx, bson.M{
		"customer_id": customerID, "product_id": productID, "answered_at": bson.M{"$exists": false},
	})
}

func (r *ProductQuestionRepository) PageForProduct(
	ctx context.Context,
	productID model.ID,
	page model.PageRequest,
) ([]model.ProductQuestion, model.PageMeta, error) {
	return findPage[model.ProductQuestion](ctx, r.questions, bson.M{"product_id": productID}, newestQuestionsFirst, page)
}

func (r *ProductQuestionRepository) PageForSeller(
	ctx context.Context,
	sellerID model.ID,
	unansweredOnly bool,
	page model.PageRequest,
) ([]model.ProductQuestion, model.PageMeta, error) {
	filter := bson.M{"seller_id": sellerID}
	if unansweredOnly {
		filter["answered_at"] = bson.M{"$exists": false}
	}
	// A missing answered_at sorts first, so unanswered questions lead.
	sort := bson.D{{Key: "answered_at", Value: 1}, {Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}
	return findPage[model.ProductQuestion](ctx, r.questions, filter, sort, page)
}

func (r *ProductQuestionRepository) Answer(
	ctx context.Context,
	id, sellerID model.ID,
	answer string,
	at time.Time,
) (bool, error) {
	result, err := r.questions.UpdateOne(ctx,
		bson.M{"_id": id, "seller_id": sellerID},
		bson.M{"$set": bson.M{"answer": answer, "answered_at": at.UTC(), "updated_at": at.UTC()}},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *ProductQuestionRepository) PageAdmin(
	ctx context.Context,
	search string,
	page model.PageRequest,
) ([]model.ProductQuestion, model.PageMeta, error) {
	filter := searchFilter(search, "question", "answer", "customer_name")
	return findPage[model.ProductQuestion](ctx, r.questions, filter, newestQuestionsFirst, page)
}

func (r *ProductQuestionRepository) Delete(ctx context.Context, id model.ID) (bool, error) {
	result, err := r.questions.DeleteOne(ctx, bson.M{"_id": id})
	if err != nil {
		return false, err
	}
	return result.DeletedCount == 1, nil
}
