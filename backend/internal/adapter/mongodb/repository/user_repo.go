package repository

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

// Compile-time proof that the MongoDB implementation satisfies the domain port.
var (
	_ domain.UserRepository        = (*UserRepository)(nil)
	_ domain.AddressBookRepository = (*UserRepository)(nil)
	_ domain.ConsentRepository     = (*UserRepository)(nil)
)

type UserRepository struct {
	collection *mongo.Collection
	profiles   *mongo.Collection
}

func NewUserRepository(db *mongo.Database) *UserRepository {
	return &UserRepository{
		collection: db.Collection("users"),
		profiles:   db.Collection("seller_profiles"),
	}
}

func (r *UserRepository) Create(ctx context.Context, user *model.User) error {
	if user.ID.IsZero() {
		user.ID = model.NewID()
	}
	user.Email = strings.ToLower(strings.TrimSpace(user.Email))
	user.CreatedAt = time.Now().UTC()
	user.UpdatedAt = user.CreatedAt
	_, err := r.collection.InsertOne(ctx, user)
	if mongo.IsDuplicateKeyError(err) {
		return domain.ErrEmailAlreadyExists
	}
	return err
}

func (r *UserRepository) FindByEmail(ctx context.Context, email string) (*model.User, error) {
	var user model.User
	err := r.collection.FindOne(ctx, bson.M{"email": strings.ToLower(strings.TrimSpace(email))}).Decode(&user)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &user, err
}

func (r *UserRepository) FindByID(ctx context.Context, id model.ID) (*model.User, error) {
	var user model.User
	err := r.collection.FindOne(ctx, bson.M{"_id": id}).Decode(&user)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &user, err
}

func (r *UserRepository) FindAll(ctx context.Context) ([]model.User, error) {
	cursor, err := r.collection.Find(ctx, bson.M{}, nil)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var users []model.User
	if err := cursor.All(ctx, &users); err != nil {
		return nil, err
	}
	return users, nil
}

func (r *UserRepository) SetBanned(ctx context.Context, id model.ID, banned bool) error {
	now := time.Now().UTC()
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": id},
		bson.M{"$set": bson.M{"banned": banned, "updated_at": now}},
	)
	if err != nil {
		return err
	}
	if result.MatchedCount == 0 {
		return domain.ErrNotFound
	}
	profileStatus := model.SellerProfileStatusActive
	if banned {
		profileStatus = model.SellerProfileStatusSuspended
	}
	_, err = r.profiles.UpdateOne(
		ctx,
		bson.M{"seller_id": id},
		bson.M{"$set": bson.M{
			"status":     profileStatus,
			"updated_at": now,
		}},
	)
	return err
}

func (r *UserRepository) UpdateProfile(ctx context.Context, id model.ID, req model.UpdateProfileRequest) error {
	_, err := r.collection.UpdateOne(ctx, bson.M{"_id": id}, bson.M{"$set": bson.M{
		"name": req.Name, "lastname": req.Lastname, "age": req.Age,
		"gender": req.Gender, "address": req.Address, "profile_image": req.ProfileImage,
		"updated_at": time.Now().UTC(),
	}})
	return err
}

// SetProfileImage stores the reference of the user's uploaded profile photo.
func (r *UserRepository) SetProfileImage(ctx context.Context, id model.ID, url string) error {
	result, err := r.collection.UpdateOne(ctx, bson.M{"_id": id}, bson.M{"$set": bson.M{
		"profile_image": url, "updated_at": time.Now().UTC(),
	}})
	if err != nil {
		return err
	}
	if result.MatchedCount == 0 {
		return domain.ErrNotFound
	}
	return nil
}

func (r *UserRepository) UpdatePassword(
	ctx context.Context,
	id model.ID,
	passwordHash string,
	changedAt time.Time,
) error {
	changedAt = changedAt.UTC()
	result, err := r.collection.UpdateOne(ctx, bson.M{"_id": id}, bson.M{"$set": bson.M{
		"password":            passwordHash,
		"password_changed_at": changedAt,
		"updated_at":          changedAt,
	}})
	if err != nil {
		return err
	}
	if result.MatchedCount == 0 {
		return domain.ErrNotFound
	}
	return nil
}

func (r *UserRepository) MarkEmailVerified(ctx context.Context, id model.ID, verifiedAt time.Time) error {
	verifiedAt = verifiedAt.UTC()
	result, err := r.collection.UpdateOne(ctx, bson.M{"_id": id}, bson.M{"$set": bson.M{
		"email_verified":    true,
		"email_verified_at": verifiedAt,
		"updated_at":        verifiedAt,
	}})
	if err != nil {
		return err
	}
	if result.MatchedCount == 0 {
		return domain.ErrNotFound
	}
	return nil
}

func (r *UserRepository) ChangeEmail(ctx context.Context, id model.ID, from, to string, at time.Time) error {
	at = at.UTC()
	result, err := r.collection.UpdateOne(ctx, bson.M{"_id": id, "email": from}, bson.M{"$set": bson.M{
		"email":             to,
		"email_verified":    true,
		"email_verified_at": at,
		"updated_at":        at,
	}})
	if mongo.IsDuplicateKeyError(err) {
		return domain.ErrEmailAlreadyExists
	}
	if err != nil {
		return err
	}
	if result.MatchedCount == 0 {
		return domain.ErrNotFound
	}
	return nil
}

func (r *UserRepository) ReplaceRoles(ctx context.Context, id model.ID, from, to []string) (bool, error) {
	if from == nil {
		from = []string{}
	}
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": id, "role": from},
		bson.M{"$set": bson.M{"role": to, "updated_at": time.Now().UTC()}},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *UserRepository) SaveAddresses(
	ctx context.Context,
	userID model.ID,
	expectedUpdatedAt time.Time,
	addresses []model.Address,
	legacyAddress string,
	now time.Time,
) (bool, error) {
	if addresses == nil {
		addresses = []model.Address{}
	}
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": userID, "updated_at": expectedUpdatedAt.UTC()},
		bson.M{"$set": bson.M{
			"addresses":  addresses,
			"address":    legacyAddress,
			"updated_at": now.UTC(),
		}},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *UserRepository) ApplySeller(ctx context.Context, id model.ID, req model.SellerApplyRequest) error {
	_, err := r.collection.UpdateOne(ctx, bson.M{"_id": id}, bson.M{"$set": bson.M{
		"shop_name": req.ShopName, "shop_location": req.ShopLocation,
		"tax_payer_number": req.TaxPayerNumber, "seller_status": "pending",
		"updated_at": time.Now().UTC(),
	}})
	return err
}

func (r *UserRepository) ApproveSeller(ctx context.Context, id model.ID) error {
	result, err := r.collection.UpdateOne(ctx, bson.M{"_id": id}, bson.M{
		"$addToSet": bson.M{"role": "seller"},
		"$set": bson.M{
			"seller_status": "approved",
			"updated_at":    time.Now().UTC(),
		},
	})
	if err != nil {
		return err
	}
	if result.MatchedCount == 0 {
		return domain.ErrNotFound
	}
	user, err := r.FindByID(ctx, id)
	if err != nil {
		return err
	}
	return ensureSellerProfileDocument(ctx, r.profiles, user)
}

// SetConsent replaces the entry for consent.Purpose, or appends one when the
// user has none. Each update is a single atomic write, so concurrent changes
// to different purposes never overwrite each other.
func (r *UserRepository) SetConsent(ctx context.Context, userID model.ID, consent model.Consent) error {
	consent.UpdatedAt = consent.UpdatedAt.UTC()
	for range 3 {
		replaced, err := r.collection.UpdateOne(ctx,
			bson.M{"_id": userID, "consents.purpose": consent.Purpose},
			bson.M{"$set": bson.M{"consents.$": consent, "updated_at": consent.UpdatedAt}},
		)
		if err != nil {
			return err
		}
		if replaced.MatchedCount > 0 {
			return nil
		}
		appended, err := r.collection.UpdateOne(ctx,
			bson.M{"_id": userID, "consents.purpose": bson.M{"$ne": consent.Purpose}},
			bson.M{
				"$push": bson.M{"consents": consent},
				"$set":  bson.M{"updated_at": consent.UpdatedAt},
			},
		)
		if err != nil {
			return err
		}
		if appended.MatchedCount > 0 {
			return nil
		}
		// Neither matched: the user is gone, or a concurrent request appended
		// this purpose between the two updates (then the replace will match).
		exists, err := r.collection.CountDocuments(ctx, bson.M{"_id": userID})
		if err != nil {
			return err
		}
		if exists == 0 {
			return domain.ErrNotFound
		}
	}
	return fmt.Errorf("set %s consent: concurrent updates did not settle", consent.Purpose)
}

// Page returns one page of the users matching filter: its search (name,
// email or role) and status, newest first.
func (r *UserRepository) Page(
	ctx context.Context,
	page model.PageRequest,
	filter model.UserListFilter,
) ([]model.User, model.PageMeta, error) {
	query := allOf(
		searchFilter(filter.Search, "name", "lastname", "email", "role"),
		userStatusFilter(filter.Status),
	)
	return findPage[model.User](ctx, r.collection, query,
		bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}, page)
}

// userStatusFilter narrows users to one account status; all matches every user.
func userStatusFilter(status model.UserStatusFilter) bson.M {
	switch status {
	case model.UserStatusActive:
		return bson.M{"banned": bson.M{"$ne": true}}
	case model.UserStatusBanned:
		return bson.M{"banned": true}
	case model.UserStatusAdmin:
		return bson.M{"role": "admin"}
	case model.UserStatusAll:
		return bson.M{}
	}
	return bson.M{}
}
