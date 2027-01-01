package repository

import (
	"context"
	"errors"
	"fmt"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

var _ domain.HomeBannerRepository = (*HomeBannerRepository)(nil)

// bannerListID is the only document of the collection.
const bannerListID = "home"

// HomeBannerRepository keeps the whole list in one document, so its order and
// contents always change together.
type HomeBannerRepository struct {
	lists *mongo.Collection
}

func NewHomeBannerRepository(db *mongo.Database) *HomeBannerRepository {
	return &HomeBannerRepository{lists: db.Collection("home_banners")}
}

type homeBannerDocument struct {
	TitleEN   string     `bson:"title_en"`
	TitleTH   string     `bson:"title_th"`
	TextEN    string     `bson:"text_en,omitempty"`
	TextTH    string     `bson:"text_th,omitempty"`
	Image     string     `bson:"image,omitempty"`
	LinkType  string     `bson:"link_type,omitempty"`
	LinkValue string     `bson:"link_value,omitempty"`
	StartsAt  *time.Time `bson:"starts_at,omitempty"`
	EndsAt    *time.Time `bson:"ends_at,omitempty"`
}

func (r *HomeBannerRepository) Get(ctx context.Context) (model.HomeBannerList, error) {
	var document struct {
		Version int64                `bson:"version"`
		Items   []homeBannerDocument `bson:"items"`
	}
	list := model.HomeBannerList{Items: []model.HomeBanner{}}
	err := r.lists.FindOne(ctx, bson.M{"_id": bannerListID}).Decode(&document)
	if err != nil && !errors.Is(err, mongo.ErrNoDocuments) {
		return list, fmt.Errorf("find home banners: %w", err)
	}
	list.Version = document.Version
	for _, item := range document.Items {
		list.Items = append(list.Items, model.HomeBanner(item))
	}
	return list, nil
}

func (r *HomeBannerRepository) Save(ctx context.Context, version int64, items []model.HomeBanner) (bool, error) {
	documents := make([]homeBannerDocument, 0, len(items))
	for _, item := range items {
		documents = append(documents, homeBannerDocument(item))
	}
	changes := bson.M{"version": version + 1, "items": documents, "updated_at": time.Now().UTC()}
	if version == 0 {
		changes["_id"] = bannerListID
		_, err := r.lists.InsertOne(ctx, changes)
		if mongo.IsDuplicateKeyError(err) {
			return false, nil
		}
		return err == nil, err
	}
	result, err := r.lists.UpdateOne(ctx, bson.M{"_id": bannerListID, "version": version}, bson.M{"$set": changes})
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}
