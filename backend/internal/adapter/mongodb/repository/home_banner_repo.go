package repository

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.HomeBannerRepository = (*HomeBannerRepository)(nil)

// bannerListID is the only document of the collection.
const bannerListID = "home"

// HomeBannerRepository keeps the whole list in one document, so its order and
// contents always change together.
type HomeBannerRepository struct {
	lists  *mongo.Collection
	totals *mongo.Collection
}

func NewHomeBannerRepository(db *mongo.Database) *HomeBannerRepository {
	return &HomeBannerRepository{lists: db.Collection("home_banners"), totals: db.Collection("home_banner_totals")}
}

type homeBannerDocument struct {
	ID        string     `bson:"id,omitempty"`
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
		banner := model.HomeBanner(item)
		if banner.ID == "" {
			banner.ID = bannerIDBefore(banner)
		}
		list.Items = append(list.Items, banner)
	}
	return list, nil
}

// bannerIDBefore names a banner saved before banners had ids. It stays the same
// until the list is saved, which stores it.
func bannerIDBefore(banner model.HomeBanner) string {
	sum := sha256.Sum256([]byte(banner.TitleEN + "\n" + banner.TitleTH + "\n" + banner.LinkType + banner.LinkValue))
	return hex.EncodeToString(sum[:12])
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

func (r *HomeBannerRepository) Count(ctx context.Context, views model.BannerViews) error {
	var changes []mongo.WriteModel
	for field, ids := range map[string][]string{"shown": views.Shown, "tapped": views.Tapped} {
		for _, id := range ids {
			changes = append(changes, mongo.NewUpdateOneModel().SetFilter(bson.M{"_id": id}).
				SetUpdate(bson.M{"$inc": bson.M{field: int64(1)}}).SetUpsert(true))
		}
	}
	if len(changes) == 0 {
		return nil
	}
	_, err := r.totals.BulkWrite(ctx, changes, options.BulkWrite().SetOrdered(false))
	if err != nil {
		return fmt.Errorf("count banner views: %w", err)
	}
	return nil
}

func (r *HomeBannerRepository) Totals(ctx context.Context) (map[string]model.BannerTotals, error) {
	cursor, err := r.totals.Find(ctx, bson.M{})
	if err != nil {
		return nil, fmt.Errorf("find banner totals: %w", err)
	}
	var documents []struct {
		ID     string `bson:"_id"`
		Shown  int64  `bson:"shown"`
		Tapped int64  `bson:"tapped"`
	}
	if err := cursor.All(ctx, &documents); err != nil {
		return nil, fmt.Errorf("read banner totals: %w", err)
	}
	totals := make(map[string]model.BannerTotals, len(documents))
	for _, document := range documents {
		totals[document.ID] = model.BannerTotals{Shown: document.Shown, Tapped: document.Tapped}
	}
	return totals, nil
}

func (r *HomeBannerRepository) KeepTotals(ctx context.Context, ids []string) error {
	if _, err := r.totals.DeleteMany(ctx, bson.M{"_id": bson.M{"$nin": ids}}); err != nil {
		return fmt.Errorf("forget banner totals: %w", err)
	}
	return nil
}
