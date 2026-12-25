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

var _ domain.ShopStaffRepository = (*ShopStaffRepository)(nil)

type ShopStaffRepository struct {
	staff    *mongo.Collection
	activity *mongo.Collection
}

func NewShopStaffRepository(db *mongo.Database) *ShopStaffRepository {
	return &ShopStaffRepository{staff: db.Collection("shop_staff"), activity: db.Collection("shop_staff_activity")}
}

type shopStaffDocument struct {
	ID          model.ID   `bson:"_id"`
	ShopID      model.ID   `bson:"shop_id"`
	ShopName    string     `bson:"shop_name"`
	UserID      *model.ID  `bson:"user_id,omitempty"`
	Name        string     `bson:"name"`
	Email       string     `bson:"email"`
	Permissions []string   `bson:"permissions"`
	Status      string     `bson:"status"`
	InvitedAt   time.Time  `bson:"created_at"`
	JoinedAt    *time.Time `bson:"joined_at,omitempty"`
}

func (d shopStaffDocument) model() model.ShopStaff {
	staff := model.ShopStaff{
		ID: d.ID, ShopID: d.ShopID, ShopName: d.ShopName, Name: d.Name, Email: d.Email,
		Permissions: d.Permissions, Status: d.Status, InvitedAt: d.InvitedAt, JoinedAt: d.JoinedAt,
	}
	if d.UserID != nil {
		staff.UserID = *d.UserID
	}
	return staff
}

type shopStaffActivityDocument struct {
	ID        model.ID  `bson:"_id"`
	ShopID    model.ID  `bson:"shop_id"`
	UserID    model.ID  `bson:"user_id"`
	Name      string    `bson:"name"`
	Action    string    `bson:"action"`
	TargetID  string    `bson:"target_id"`
	CreatedAt time.Time `bson:"created_at"`
}

func (r *ShopStaffRepository) Invite(ctx context.Context, staff *model.ShopStaff) error {
	staff.ID = model.NewID()
	_, err := r.staff.InsertOne(ctx, shopStaffDocument{
		ID: staff.ID, ShopID: staff.ShopID, ShopName: staff.ShopName, Email: staff.Email,
		Permissions: staff.Permissions, Status: staff.Status, InvitedAt: staff.InvitedAt,
	})
	if mongo.IsDuplicateKeyError(err) {
		return domain.ErrStaffExists
	}
	return err
}

func (r *ShopStaffRepository) List(ctx context.Context, shopID model.ID) ([]model.ShopStaff, error) {
	return r.find(ctx, bson.M{"shop_id": shopID})
}

func (r *ShopStaffRepository) Invitations(ctx context.Context, email string) ([]model.ShopStaff, error) {
	return r.find(ctx, bson.M{"email": email, "status": model.StaffInvited})
}

func (r *ShopStaffRepository) find(ctx context.Context, filter bson.M) ([]model.ShopStaff, error) {
	cursor, err := r.staff.Find(ctx, filter, options.Find().SetSort(bson.D{{Key: "_id", Value: 1}}))
	if err != nil {
		return nil, err
	}
	var documents []shopStaffDocument
	if err := cursor.All(ctx, &documents); err != nil {
		return nil, err
	}
	staff := make([]model.ShopStaff, 0, len(documents))
	for _, document := range documents {
		staff = append(staff, document.model())
	}
	return staff, nil
}

func (r *ShopStaffRepository) Working(ctx context.Context, userID model.ID) (*model.ShopStaff, error) {
	var document shopStaffDocument
	err := r.staff.FindOne(ctx, bson.M{"user_id": userID}).Decode(&document)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	staff := document.model()
	return &staff, nil
}

func (r *ShopStaffRepository) Accept(ctx context.Context, id model.ID, user *model.User, at time.Time) (bool, error) {
	result, err := r.staff.UpdateOne(ctx,
		bson.M{"_id": id, "email": user.Email, "status": model.StaffInvited},
		bson.M{"$set": bson.M{
			"user_id": user.ID, "name": user.Name + " " + user.Lastname,
			"status": model.StaffActive, "joined_at": at.UTC(),
		}})
	if mongo.IsDuplicateKeyError(err) {
		return false, domain.ErrStaffNotAllowed
	}
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *ShopStaffRepository) SetPermissions(
	ctx context.Context, shopID, id model.ID, permissions []string,
) (bool, error) {
	result, err := r.staff.UpdateOne(ctx, bson.M{"_id": id, "shop_id": shopID},
		bson.M{"$set": bson.M{"permissions": permissions}})
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *ShopStaffRepository) Remove(ctx context.Context, shopID, id model.ID) (bool, error) {
	return r.delete(ctx, bson.M{"_id": id, "shop_id": shopID})
}

func (r *ShopStaffRepository) Leave(ctx context.Context, id model.ID, user *model.User) (bool, error) {
	own := bson.A{bson.M{"user_id": user.ID}}
	if user.EmailVerified {
		own = append(own, bson.M{"email": user.Email, "status": model.StaffInvited})
	}
	return r.delete(ctx, bson.M{"_id": id, "$or": own})
}

func (r *ShopStaffRepository) delete(ctx context.Context, filter bson.M) (bool, error) {
	result, err := r.staff.DeleteOne(ctx, filter)
	if err != nil {
		return false, err
	}
	return result.DeletedCount == 1, nil
}

func (r *ShopStaffRepository) Record(ctx context.Context, activity *model.ShopStaffActivity) error {
	activity.ID = model.NewID()
	_, err := r.activity.InsertOne(ctx, shopStaffActivityDocument(*activity))
	return err
}

func (r *ShopStaffRepository) Activity(
	ctx context.Context, shopID model.ID, page model.PageRequest,
) ([]model.ShopStaffActivity, model.PageMeta, error) {
	documents, meta, err := findPage[shopStaffActivityDocument](ctx, r.activity, bson.M{"shop_id": shopID},
		bson.D{{Key: "_id", Value: -1}}, page)
	if err != nil {
		return nil, meta, err
	}
	activity := make([]model.ShopStaffActivity, 0, len(documents))
	for _, document := range documents {
		activity = append(activity, model.ShopStaffActivity(document))
	}
	return activity, meta, nil
}

// activityOf returns everything the user did for shops, oldest first.
func (r *ShopStaffRepository) activityOf(ctx context.Context, userID model.ID) ([]model.ShopStaffActivity, error) {
	var documents []shopStaffActivityDocument
	if err := findAllOldestFirst(ctx, r.activity, bson.M{"user_id": userID}, &documents); err != nil {
		return nil, err
	}
	activity := make([]model.ShopStaffActivity, 0, len(documents))
	for _, document := range documents {
		activity = append(activity, model.ShopStaffActivity(document))
	}
	return activity, nil
}
