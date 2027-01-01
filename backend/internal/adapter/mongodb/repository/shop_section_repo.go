package repository

import (
	"context"
	"errors"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.ShopSectionRepository = (*ShopSectionRepository)(nil)

// ShopSectionRepository keeps one document per seller, under the seller's id.
type ShopSectionRepository struct {
	shops *mongo.Collection
}

func NewShopSectionRepository(db *mongo.Database) *ShopSectionRepository {
	return &ShopSectionRepository{shops: db.Collection("shop_sections")}
}

type shopSectionsDocument struct {
	Featured  []model.ID            `bson:"featured"`
	Sections  []shopSectionDocument `bson:"sections"`
	UpdatedAt time.Time             `bson:"updated_at"`
}

type shopSectionDocument struct {
	Name       string     `bson:"name"`
	ProductIDs []model.ID `bson:"product_ids"`
}

func (r *ShopSectionRepository) Get(ctx context.Context, sellerID model.ID) (model.ShopSections, error) {
	sections := model.ShopSections{Featured: []model.ID{}, Sections: []model.ShopSection{}}
	var document shopSectionsDocument
	err := r.shops.FindOne(ctx, bson.M{"_id": sellerID}).Decode(&document)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return sections, nil
	}
	if err != nil {
		return sections, err
	}
	sections.Featured = append(sections.Featured, document.Featured...)
	for _, section := range document.Sections {
		sections.Sections = append(sections.Sections, model.ShopSection(section))
	}
	return sections, nil
}

func (r *ShopSectionRepository) Save(ctx context.Context, sellerID model.ID, sections model.ShopSections) error {
	document := shopSectionsDocument{
		Featured: sections.Featured, Sections: make([]shopSectionDocument, len(sections.Sections)),
		UpdatedAt: time.Now().UTC(),
	}
	for i, section := range sections.Sections {
		document.Sections[i] = shopSectionDocument(section)
	}
	_, err := r.shops.UpdateOne(ctx, bson.M{"_id": sellerID}, bson.M{"$set": document}, options.UpdateOne().SetUpsert(true))
	return err
}
