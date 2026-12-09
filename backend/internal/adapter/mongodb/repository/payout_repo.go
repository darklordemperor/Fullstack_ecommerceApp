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

var (
	_ domain.SellerLedgerRepository  = (*SellerLedgerRepository)(nil)
	_ domain.PayoutRepository        = (*PayoutRepository)(nil)
	_ domain.PayoutAccountRepository = (*PayoutAccountRepository)(nil)
)

// SellerLedgerRepository keeps seller_ledger entries and a per-seller
// version in seller_balances used only to serialize payouts.
type SellerLedgerRepository struct {
	entries  *mongo.Collection
	balances *mongo.Collection
}

func NewSellerLedgerRepository(db *mongo.Database) *SellerLedgerRepository {
	return &SellerLedgerRepository{entries: db.Collection("seller_ledger"), balances: db.Collection("seller_balances")}
}

func (r *SellerLedgerRepository) Append(ctx context.Context, entry *model.SellerLedgerEntry) (bool, error) {
	entry.ID = model.NewID()
	_, err := r.entries.InsertOne(ctx, entry)
	if mongo.IsDuplicateKeyError(err) {
		return false, nil
	}
	return err == nil, err
}

func (r *SellerLedgerRepository) FindSale(ctx context.Context, orderID model.ID) (*model.SellerLedgerEntry, error) {
	var entry model.SellerLedgerEntry
	err := r.entries.FindOne(ctx, bson.M{"order_id": orderID, "kind": model.LedgerKindSale}).Decode(&entry)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &entry, nil
}

// balanceStage sums a seller's entries into pending, available and paid out.
func balanceGroup(now time.Time) bson.M {
	matured := bson.M{"$lte": bson.A{"$available_at", now}}
	return bson.M{
		"_id": "$seller_id",
		"pending": bson.M{"$sum": bson.M{"$cond": bson.A{
			bson.M{"$and": bson.A{bson.M{"$eq": bson.A{"$kind", model.LedgerKindSale}}, bson.M{"$not": bson.A{matured}}}},
			"$net_satang", 0,
		}}},
		"available": bson.M{"$sum": bson.M{"$cond": bson.A{matured, "$net_satang", 0}}},
		"paid": bson.M{"$sum": bson.M{"$cond": bson.A{
			bson.M{"$eq": bson.A{"$kind", model.LedgerKindPayout}}, bson.M{"$subtract": bson.A{0, "$net_satang"}}, 0,
		}}},
	}
}

type balanceRow struct {
	SellerID  model.ID `bson:"_id"`
	Pending   int64    `bson:"pending"`
	Available int64    `bson:"available"`
	Paid      int64    `bson:"paid"`
}

func (r *SellerLedgerRepository) Balance(ctx context.Context, sellerID model.ID, now time.Time) (model.SellerBalance, error) {
	cursor, err := r.entries.Aggregate(ctx, mongo.Pipeline{
		{{Key: "$match", Value: bson.M{"seller_id": sellerID}}},
		{{Key: "$group", Value: balanceGroup(now)}},
	})
	if err != nil {
		return model.SellerBalance{}, err
	}
	var rows []balanceRow
	if err := cursor.All(ctx, &rows); err != nil {
		return model.SellerBalance{}, err
	}
	if len(rows) == 0 {
		return model.SellerBalance{}, nil
	}
	return model.SellerBalance{
		PendingSatang: rows[0].Pending, AvailableSatang: rows[0].Available, PaidOutSatang: rows[0].Paid,
	}, nil
}

func (r *SellerLedgerRepository) Page(
	ctx context.Context,
	sellerID model.ID,
	page model.PageRequest,
) ([]model.SellerLedgerEntry, model.PageMeta, error) {
	newestFirst := bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}
	return findPage[model.SellerLedgerEntry](ctx, r.entries, bson.M{"seller_id": sellerID}, newestFirst, page)
}

func (r *SellerLedgerRepository) PageBalances(
	ctx context.Context,
	now time.Time,
	page model.PageRequest,
) ([]model.SellerPayoutBalance, model.PageMeta, error) {
	cursor, err := r.entries.Aggregate(ctx, mongo.Pipeline{
		{{Key: "$group", Value: balanceGroup(now)}},
		{{Key: "$match", Value: bson.M{"available": bson.M{"$gt": 0}}}},
		{{Key: "$facet", Value: bson.M{
			"rows": bson.A{
				bson.M{"$sort": bson.D{{Key: "available", Value: -1}, {Key: "_id", Value: 1}}},
				bson.M{"$skip": page.Skip()},
				bson.M{"$limit": int64(page.Limit)},
			},
			"total": bson.A{bson.M{"$count": "n"}},
		}}},
	})
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	var faceted []struct {
		Rows  []balanceRow `bson:"rows"`
		Total []struct {
			N int64 `bson:"n"`
		} `bson:"total"`
	}
	if err := cursor.All(ctx, &faceted); err != nil {
		return nil, model.PageMeta{}, err
	}
	balances := []model.SellerPayoutBalance{}
	var total int64
	if len(faceted) == 1 {
		for _, row := range faceted[0].Rows {
			balances = append(balances, model.SellerPayoutBalance{
				SellerID: row.SellerID, AvailableSatang: row.Available, PendingSatang: row.Pending,
			})
		}
		if len(faceted[0].Total) == 1 {
			total = faceted[0].Total[0].N
		}
	}
	return balances, model.NewPageMeta(page, total), nil
}

func (r *SellerLedgerRepository) LockSeller(ctx context.Context, sellerID model.ID) error {
	_, err := r.balances.UpdateOne(ctx, bson.M{"seller_id": sellerID},
		bson.M{"$inc": bson.M{"payout_version": 1}}, options.UpdateOne().SetUpsert(true))
	return err
}

// PayoutRepository keeps payouts in seller_payouts.
type PayoutRepository struct {
	payouts *mongo.Collection
}

func NewPayoutRepository(db *mongo.Database) *PayoutRepository {
	return &PayoutRepository{payouts: db.Collection("seller_payouts")}
}

func (r *PayoutRepository) Create(ctx context.Context, payout *model.SellerPayout) error {
	_, err := r.payouts.InsertOne(ctx, payout)
	return err
}

func (r *PayoutRepository) Page(
	ctx context.Context,
	sellerID model.ID,
	page model.PageRequest,
) ([]model.SellerPayout, model.PageMeta, error) {
	filter := bson.M{}
	if !sellerID.IsZero() {
		filter["seller_id"] = sellerID
	}
	newestFirst := bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}
	return findPage[model.SellerPayout](ctx, r.payouts, filter, newestFirst, page)
}

// PayoutAccountRepository keeps one account per seller in
// seller_payout_accounts, separate from the public seller profile.
type PayoutAccountRepository struct {
	accounts *mongo.Collection
}

func NewPayoutAccountRepository(db *mongo.Database) *PayoutAccountRepository {
	return &PayoutAccountRepository{accounts: db.Collection("seller_payout_accounts")}
}

func (r *PayoutAccountRepository) Get(ctx context.Context, sellerID model.ID) (*model.PayoutAccount, error) {
	var account model.PayoutAccount
	err := r.accounts.FindOne(ctx, bson.M{"seller_id": sellerID}).Decode(&account)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &account, nil
}

func (r *PayoutAccountRepository) Save(ctx context.Context, account *model.PayoutAccount) error {
	_, err := r.accounts.UpdateOne(ctx, bson.M{"seller_id": account.SellerID},
		bson.M{"$set": account}, options.UpdateOne().SetUpsert(true))
	return err
}

func (r *PayoutAccountRepository) Has(ctx context.Context, sellerIDs []model.ID) (map[model.ID]bool, error) {
	has := map[model.ID]bool{}
	if len(sellerIDs) == 0 {
		return has, nil
	}
	cursor, err := r.accounts.Find(ctx, bson.M{"seller_id": bson.M{"$in": sellerIDs}},
		options.Find().SetProjection(bson.M{"seller_id": 1}))
	if err != nil {
		return nil, err
	}
	var rows []struct {
		SellerID model.ID `bson:"seller_id"`
	}
	if err := cursor.All(ctx, &rows); err != nil {
		return nil, err
	}
	for _, row := range rows {
		has[row.SellerID] = true
	}
	return has, nil
}
