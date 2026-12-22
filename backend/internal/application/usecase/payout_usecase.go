package usecase

import (
	"context"
	"fmt"
	"log/slog"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type payoutOrders interface {
	FindByID(ctx context.Context, orderID model.ID) (*model.Order, error)
	FindSettledAfter(ctx context.Context, afterID model.ID, limit int) ([]model.Order, error)
}

type payoutShops interface {
	FindBySellerID(ctx context.Context, sellerID model.ID) (*model.SellerProfile, error)
}

// SellerPayoutUsecase keeps the seller ledger: a sale when an order is
// delivered (pending until the hold ends), a reversal when its refund
// completes, and payouts admins record after transferring money
// off-platform. Admin actions are audited through AdminUsecase.
type SellerPayoutUsecase struct {
	ledger        domain.SellerLedgerRepository
	payouts       domain.PayoutRepository
	accounts      domain.PayoutAccountRepository
	orders        payoutOrders
	shops         payoutShops
	commissionBPS int
	hold          time.Duration
	now           func() time.Time
}

func NewSellerPayoutUsecase(
	ledger domain.SellerLedgerRepository,
	payouts domain.PayoutRepository,
	accounts domain.PayoutAccountRepository,
	orders payoutOrders,
	shops payoutShops,
	commissionBPS int,
	hold time.Duration,
) *SellerPayoutUsecase {
	return &SellerPayoutUsecase{
		ledger: ledger, payouts: payouts, accounts: accounts, orders: orders, shops: shops,
		commissionBPS: commissionBPS, hold: hold, now: func() time.Time { return time.Now().UTC() },
	}
}

// RecordSale books a delivered order's earnings. It runs inside the
// delivery transaction and is idempotent per order.
func (u *SellerPayoutUsecase) RecordSale(ctx context.Context, order model.Order) error {
	entry := model.SaleEntry(order, u.commissionBPS, u.hold, u.now())
	if _, err := u.ledger.Append(ctx, &entry); err != nil {
		return fmt.Errorf("record sale: %w", err)
	}
	return nil
}

// RecordRefund books a completed refund against the order's sale,
// available at once: the whole sale negated for a refunded order, or the
// returned items' share (less their share of the shop's discount, with
// commission on that, no shipping) for a partial refund. Idempotent per
// order; the startup backfill also adds any reversal a failure here missed.
func (u *SellerPayoutUsecase) RecordRefund(ctx context.Context, orderID model.ID) error {
	order, err := u.orders.FindByID(ctx, orderID)
	if err != nil || order == nil {
		return err
	}
	if order.Status != model.OrderStatusRefunded && order.RefundedItemsSatang <= 0 {
		return nil
	}
	sale, err := u.ledger.FindSale(ctx, orderID)
	if err != nil {
		return fmt.Errorf("find sale: %w", err)
	}
	if sale == nil {
		if order.DeliveredAt == nil {
			return nil
		}
		entry := model.SaleEntry(*order, u.commissionBPS, u.hold, u.now())
		if _, err := u.ledger.Append(ctx, &entry); err != nil {
			return fmt.Errorf("record sale: %w", err)
		}
		if sale, err = u.ledger.FindSale(ctx, orderID); err != nil || sale == nil {
			return err
		}
	}
	now := u.now()
	reversal := model.SellerLedgerEntry{
		SellerID: sale.SellerID, Kind: model.LedgerKindRefundReversal, OrderID: orderID,
		ItemsSatang: -sale.ItemsSatang, CommissionSatang: -sale.CommissionSatang,
		ShippingSatang: -sale.ShippingSatang, NetSatang: -sale.NetSatang,
		AvailableAt: now, CreatedAt: now,
	}
	if order.Status != model.OrderStatusRefunded {
		items := order.RefundedItemsSatang -
			model.ShareOf(order.SellerDiscountSatang, order.RefundedItemsSatang, order.SubtotalSatang)
		items = max(0, min(items, sale.ItemsSatang))
		commission := min((items*int64(u.commissionBPS)+5000)/10000, sale.CommissionSatang)
		reversal.ItemsSatang, reversal.CommissionSatang = -items, -commission
		reversal.ShippingSatang, reversal.NetSatang = 0, -(items - commission)
	}
	if _, err := u.ledger.Append(ctx, &reversal); err != nil {
		return fmt.Errorf("record refund reversal: %w", err)
	}
	return nil
}

// Backfill books delivered and refunded orders from before the ledger.
// Safe to run repeatedly: entries are unique per order and kind.
func (u *SellerPayoutUsecase) Backfill(ctx context.Context) (int, error) {
	const batch = 200
	booked := 0
	var after model.ID
	for {
		orders, err := u.orders.FindSettledAfter(ctx, after, batch)
		if err != nil {
			return booked, fmt.Errorf("read settled orders: %w", err)
		}
		for _, order := range orders {
			after = order.ID
			entry := model.SaleEntry(order, u.commissionBPS, u.hold, u.now())
			added, err := u.ledger.Append(ctx, &entry)
			if err != nil {
				return booked, fmt.Errorf("backfill sale: %w", err)
			}
			if added {
				booked++
			}
			if order.Status == model.OrderStatusRefunded || order.RefundedItemsSatang > 0 {
				if err := u.RecordRefund(ctx, order.ID); err != nil {
					return booked, err
				}
			}
		}
		if len(orders) < batch {
			return booked, nil
		}
	}
}

// Summary is the seller's pending, available and paid-out totals.
func (u *SellerPayoutUsecase) Summary(ctx context.Context, sellerID model.ID) (model.SellerBalance, error) {
	balance, err := u.ledger.Balance(ctx, sellerID, u.now())
	if err != nil {
		return model.SellerBalance{}, err
	}
	balance.CommissionBPS = u.commissionBPS
	balance.HoldDays = int(u.hold / (24 * time.Hour))
	return balance, nil
}

func (u *SellerPayoutUsecase) Ledger(
	ctx context.Context,
	sellerID model.ID,
	page model.PageRequest,
) ([]model.SellerLedgerEntry, model.PageMeta, error) {
	return u.ledger.Page(ctx, sellerID, page)
}

// Account is the seller's payout account, masked; nil when none was added.
func (u *SellerPayoutUsecase) Account(ctx context.Context, sellerID model.ID) (*model.MaskedPayoutAccount, error) {
	account, err := u.accounts.Get(ctx, sellerID)
	if err != nil || account == nil {
		return nil, err
	}
	masked := account.Masked()
	return &masked, nil
}

func (u *SellerPayoutUsecase) SaveAccount(
	ctx context.Context,
	sellerID model.ID,
	req model.PayoutAccountRequest,
) (*model.MaskedPayoutAccount, error) {
	req = req.Normalized()
	if !req.Valid() {
		return nil, domain.ErrInvalidPayoutAccount
	}
	account := &model.PayoutAccount{
		SellerID: sellerID, BankName: req.BankName, AccountName: req.AccountName,
		AccountNumber: req.AccountNumber, UpdatedAt: u.now(),
	}
	if err := u.accounts.Save(ctx, account); err != nil {
		return nil, err
	}
	masked := account.Masked()
	return &masked, nil
}

// AdminBalances lists sellers with money available to pay, largest first.
func (u *SellerPayoutUsecase) AdminBalances(
	ctx context.Context,
	page model.PageRequest,
) ([]model.SellerPayoutBalance, model.PageMeta, error) {
	balances, meta, err := u.ledger.PageBalances(ctx, u.now(), page)
	if err != nil {
		return nil, meta, err
	}
	ids := make([]model.ID, len(balances))
	for i, balance := range balances {
		ids[i] = balance.SellerID
	}
	has, err := u.accounts.Has(ctx, ids)
	if err != nil {
		return nil, meta, err
	}
	for i := range balances {
		balances[i].HasPayoutAccount = has[balances[i].SellerID]
		balances[i].SellerName = u.shopName(ctx, balances[i].SellerID)
	}
	return balances, meta, nil
}

func (u *SellerPayoutUsecase) AdminPayouts(
	ctx context.Context,
	sellerID model.ID,
	page model.PageRequest,
) ([]model.SellerPayout, model.PageMeta, error) {
	return u.payouts.Page(ctx, sellerID, page)
}

// adminAccount is the full payout account; AdminUsecase audits the read.
func (u *SellerPayoutUsecase) adminAccount(ctx context.Context, sellerID model.ID) (*model.PayoutAccount, error) {
	account, err := u.accounts.Get(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	if account == nil {
		return nil, domain.ErrNotFound
	}
	return account, nil
}

// recordPayout runs inside AdminUsecase's audited transaction. Locking the
// seller first makes a second concurrent payout conflict and retry, when it
// sees the first one's entry and is refused if the balance no longer
// covers it.
func (u *SellerPayoutUsecase) recordPayout(
	ctx context.Context,
	actorID model.ID,
	actorEmail string,
	sellerID model.ID,
	req model.PayoutRequest,
) (*model.SellerPayout, error) {
	account, err := u.accounts.Get(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	if account == nil {
		return nil, domain.ErrPayoutAccountMissing
	}
	if err := u.ledger.LockSeller(ctx, sellerID); err != nil {
		return nil, fmt.Errorf("lock seller balance: %w", err)
	}
	now := u.now()
	balance, err := u.ledger.Balance(ctx, sellerID, now)
	if err != nil {
		return nil, err
	}
	if req.AmountSatang > balance.AvailableSatang {
		return nil, domain.ErrPayoutExceedsBalance
	}
	payout := &model.SellerPayout{
		ID: model.NewID(), SellerID: sellerID, SellerName: u.shopName(ctx, sellerID),
		AmountSatang: req.AmountSatang, Reference: strings.TrimSpace(req.Reference),
		Note: strings.TrimSpace(req.Note), CreatedBy: actorID, CreatedByEmail: actorEmail, CreatedAt: now,
	}
	if err := u.payouts.Create(ctx, payout); err != nil {
		return nil, fmt.Errorf("record payout: %w", err)
	}
	entry := model.SellerLedgerEntry{
		SellerID: sellerID, Kind: model.LedgerKindPayout, PayoutID: payout.ID, Reference: payout.Reference,
		NetSatang: -payout.AmountSatang, AvailableAt: now, CreatedAt: now,
	}
	if _, err := u.ledger.Append(ctx, &entry); err != nil {
		return nil, fmt.Errorf("record payout entry: %w", err)
	}
	return payout, nil
}

func (u *SellerPayoutUsecase) shopName(ctx context.Context, sellerID model.ID) string {
	profile, err := u.shops.FindBySellerID(ctx, sellerID)
	if err != nil || profile == nil {
		return ""
	}
	return profile.ShopName
}

// PayoutBackfill books orders delivered before the ledger existed, once at
// startup.
func PayoutBackfill(payouts *SellerPayoutUsecase) func(context.Context) {
	return func(ctx context.Context) {
		booked, err := payouts.Backfill(ctx)
		if err != nil && ctx.Err() == nil {
			slog.ErrorContext(ctx, "payout ledger backfill failed", "error", err, "booked", booked)
			return
		}
		if booked > 0 {
			slog.InfoContext(ctx, "payout ledger backfilled", "sales", booked)
		}
	}
}
