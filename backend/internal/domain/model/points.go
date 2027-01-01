package model

import "time"

// Loyalty points. The marketplace, not the shop, pays for them: a point is
// worth one baht off a later checkout.
const (
	PointSatang = 100
	// PointEarnSatang is how much paid for products, after every discount and
	// without delivery, earns one point.
	PointEarnSatang = 100 * PointSatang
	// PointsMaxPercent is how much of a checkout's products points can pay.
	PointsMaxPercent = 50
	// PointsLifetimeYears is how long points last after they were received.
	PointsLifetimeYears = 1
	// PointsHistoryLimit is how many movements the customer sees.
	PointsHistoryLimit = 50
)

// Kinds of points movements.
const (
	PointsEarned    = "earned"
	PointsSpent     = "spent"
	PointsReleased  = "released"   // the checkout they were spent on was never paid
	PointsReturned  = "returned"   // the order they were spent on was refunded
	PointsTakenBack = "taken_back" // the order that earned them was refunded
)

// PointLot is points received together, which expire together. An order has at
// most one lot it earned and one it returned.
type PointLot struct {
	ID        ID        `json:"id"`
	UserID    ID        `json:"-"`
	OrderID   ID        `json:"order_id"`
	Kind      string    `json:"kind"`
	Points    int       `json:"points"`
	Left      int       `json:"left"`
	CreatedAt time.Time `json:"created_at"`
	ExpiresAt time.Time `json:"expires_at"`
	// Reminded says that the customer was told when these points expire.
	Reminded bool `json:"-"`
}

// PointEntry is one line of the customer's points history.
type PointEntry struct {
	ID        ID        `json:"id"`
	UserID    ID        `json:"-"`
	Kind      string    `json:"kind"`
	Points    int       `json:"points"`
	OrderID   ID        `json:"order_id,omitempty"`
	CreatedAt time.Time `json:"created_at"`
}

// PointSpend remembers which lots paid for a checkout.
type PointSpend struct {
	CheckoutID ID
	UserID     ID
	Points     int
	Parts      []PointSpendPart
	Released   bool
	CreatedAt  time.Time
}

type PointSpendPart struct {
	LotID  ID
	Points int
}

// PointsWallet is GET /users/me/points.
type PointsWallet struct {
	Balance int `json:"balance"`
	// Owed points were already spent when their order was refunded; the next
	// points received pay them back first.
	Owed int `json:"owed"`
	// The next points to expire, missing without any.
	ExpiringPoints int          `json:"expiring_points"`
	ExpiringAt     *time.Time   `json:"expiring_at,omitempty"`
	Entries        []PointEntry `json:"entries"`
}

// MaxPoints is how many points a checkout takes whose products cost
// itemsSatang after every other discount.
func MaxPoints(itemsSatang int64) int {
	return int(max(itemsSatang, 0) * PointsMaxPercent / 100 / PointSatang)
}

// PointsForOrder says how many points the order is worth now: what its
// customer earned with it, and how many of the spent ones its refund gives
// back. Both change when a refund completes.
func PointsForOrder(order Order) (earned, returned int) {
	switch {
	case order.PaymentStatus == PaymentStatusRefunded || order.Status == OrderStatusRefunded:
		return 0, int((order.PointsDiscountSatang + PointSatang/2) / PointSatang)
	case order.PaymentStatus != PaymentStatusPaid:
		return 0, 0
	}
	paid := order.SubtotalSatang - order.DiscountSatang - order.RefundedSatang
	returned = int(ShareOf(order.PointsDiscountSatang, order.RefundedItemsSatang, order.SubtotalSatang) / PointSatang)
	return int(max(paid, 0) / PointEarnSatang), returned
}

// SplitPoints shares a discount over the orders of a checkout by what their
// products cost.
func SplitPoints(orders []Order, discountSatang int64) {
	var items int64
	for _, order := range orders {
		items += order.SubtotalSatang - order.DiscountSatang
	}
	for i := range orders {
		own := orders[i].SubtotalSatang - orders[i].DiscountSatang
		share := ShareOf(discountSatang, own, items)
		items -= own
		discountSatang -= share
		orders[i].PointsDiscountSatang = share
		orders[i].PlatformDiscountSatang += share
		orders[i].DiscountSatang += share
		orders[i].TotalSatang -= share
		orders[i].Total = float64(orders[i].TotalSatang) / 100
	}
}
