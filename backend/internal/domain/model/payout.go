package model

import (
	"strings"
	"time"
	"unicode/utf8"
)

// Seller ledger entry kinds.
const (
	LedgerKindSale           = "sale"
	LedgerKindRefundReversal = "refund_reversal"
	LedgerKindPayout         = "payout"
)

// Payout limits.
const (
	PayoutReferenceMinLength = 3
	PayoutReferenceMaxLength = 100
	PayoutNoteMaxLength      = 500
	MaxCommissionBPS         = 5000
	MaxPayoutHoldDays        = 60
)

// SellerLedgerEntry is one movement of what the marketplace owes a seller.
// Sales count once delivered and become available after the hold; refund
// reversals and payouts are negative and available at once.
type SellerLedgerEntry struct {
	ID               ID        `json:"id"`
	SellerID         ID        `json:"-"`
	Kind             string    `json:"kind"`
	OrderID          ID        `json:"order_id,omitempty"`
	PayoutID         ID        `json:"payout_id,omitempty"`
	Reference        string    `json:"reference,omitempty"`
	ItemsSatang      int64     `json:"items_satang"`
	CommissionSatang int64     `json:"commission_satang"`
	ShippingSatang   int64     `json:"shipping_satang"`
	NetSatang        int64     `json:"net_satang"`
	AvailableAt      time.Time `json:"available_at"`
	CreatedAt        time.Time `json:"created_at"`
}

// SaleEntry computes what a delivered order earns its seller. Items are the
// subtotal less the seller-funded discount (platform-funded coupons are the
// platform's cost); the commission is taken from items, rounded half up;
// shipping goes to the seller in full.
func SaleEntry(order Order, commissionBPS int, hold time.Duration, now time.Time) SellerLedgerEntry {
	items := order.SubtotalSatang - order.SellerDiscountSatang
	if items < 0 {
		items = 0
	}
	commission := (items*int64(commissionBPS) + 5000) / 10000
	delivered := now
	if order.DeliveredAt != nil {
		delivered = order.DeliveredAt.UTC()
	}
	return SellerLedgerEntry{
		SellerID: order.SellerID, Kind: LedgerKindSale, OrderID: order.ID,
		ItemsSatang: items, CommissionSatang: commission, ShippingSatang: order.ShippingCostSatang,
		NetSatang:   items - commission + order.ShippingCostSatang,
		AvailableAt: delivered.Add(hold), CreatedAt: now,
	}
}

// SellerBalance summarizes a seller's ledger at a moment.
type SellerBalance struct {
	PendingSatang   int64 `json:"pending_satang"`
	AvailableSatang int64 `json:"available_satang"`
	PaidOutSatang   int64 `json:"paid_out_satang"`
	CommissionBPS   int   `json:"commission_bps"`
	HoldDays        int   `json:"hold_days"`
}

// SellerPayoutBalance is one seller with money to pay, for admins.
type SellerPayoutBalance struct {
	SellerID         ID     `json:"seller_id"`
	SellerName       string `json:"seller_name"`
	AvailableSatang  int64  `json:"available_satang"`
	PendingSatang    int64  `json:"pending_satang"`
	HasPayoutAccount bool   `json:"has_payout_account"`
}

// SellerPayout records money an admin transferred to a seller outside the
// marketplace, with the transfer's reference.
type SellerPayout struct {
	ID             ID        `json:"id"`
	SellerID       ID        `json:"seller_id"`
	SellerName     string    `json:"seller_name"`
	AmountSatang   int64     `json:"amount_satang"`
	Reference      string    `json:"reference"`
	Note           string    `json:"note,omitempty"`
	CreatedBy      ID        `json:"-"`
	CreatedByEmail string    `json:"created_by_email"`
	CreatedAt      time.Time `json:"created_at"`
}

// PayoutRequest is POST /admin/payouts.
type PayoutRequest struct {
	SellerID     string `json:"seller_id"`
	AmountSatang int64  `json:"amount_satang"`
	Reference    string `json:"reference"`
	Note         string `json:"note"`
}

// Valid checks the amount and text lengths; the balance is checked when the
// payout is recorded.
func (r PayoutRequest) Valid() bool {
	reference := strings.TrimSpace(r.Reference)
	refLength := utf8.RuneCountInString(reference)
	return r.AmountSatang > 0 &&
		refLength >= PayoutReferenceMinLength && refLength <= PayoutReferenceMaxLength &&
		utf8.RuneCountInString(strings.TrimSpace(r.Note)) <= PayoutNoteMaxLength
}

// PayoutAccount is where a seller wants to be paid. Only the seller (masked)
// and admins (in full) read it; it is never part of the public storefront.
type PayoutAccount struct {
	SellerID      ID        `json:"-"`
	BankName      string    `json:"bank_name"`
	AccountName   string    `json:"account_name"`
	AccountNumber string    `json:"account_number"`
	UpdatedAt     time.Time `json:"updated_at"`
}

// PayoutAccountRequest is PUT /seller/payout-account.
type PayoutAccountRequest struct {
	BankName      string `json:"bank_name"`
	AccountName   string `json:"account_name"`
	AccountNumber string `json:"account_number"`
}

// Normalized trims the names and drops spaces and dashes from the number.
func (r PayoutAccountRequest) Normalized() PayoutAccountRequest {
	number := strings.NewReplacer(" ", "", "-", "").Replace(strings.TrimSpace(r.AccountNumber))
	return PayoutAccountRequest{
		BankName: strings.TrimSpace(r.BankName), AccountName: strings.TrimSpace(r.AccountName),
		AccountNumber: number,
	}
}

// Valid checks a normalized request: names of 2-80 characters and an
// account number of 6-20 digits.
func (r PayoutAccountRequest) Valid() bool {
	nameOK := func(s string) bool {
		n := utf8.RuneCountInString(s)
		return n >= 2 && n <= 80
	}
	if !nameOK(r.BankName) || !nameOK(r.AccountName) || len(r.AccountNumber) < 6 || len(r.AccountNumber) > 20 {
		return false
	}
	for _, digit := range r.AccountNumber {
		if digit < '0' || digit > '9' {
			return false
		}
	}
	return true
}

// MaskedPayoutAccount is what the seller sees: the account number's last 4
// digits only.
type MaskedPayoutAccount struct {
	BankName            string    `json:"bank_name"`
	AccountName         string    `json:"account_name"`
	AccountNumberMasked string    `json:"account_number_masked"`
	UpdatedAt           time.Time `json:"updated_at"`
}

func (a PayoutAccount) Masked() MaskedPayoutAccount {
	last := a.AccountNumber
	if len(last) > 4 {
		last = last[len(last)-4:]
	}
	return MaskedPayoutAccount{
		BankName: a.BankName, AccountName: a.AccountName,
		AccountNumberMasked: "••••" + last, UpdatedAt: a.UpdatedAt,
	}
}
