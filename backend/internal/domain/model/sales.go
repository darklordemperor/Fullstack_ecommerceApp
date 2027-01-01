package model

import "time"

// Sales report bounds and presentation.
const (
	// SalesReportTimezone names the calendar the report's days follow.
	SalesReportTimezone = "Asia/Bangkok"
	// SalesReportUTCOffset is Bangkok's fixed offset (Thailand has no
	// daylight saving), as MongoDB date operators accept it.
	SalesReportUTCOffset = "+07:00"
	// SalesReportMaxDays bounds a report to one year, leap years included.
	SalesReportMaxDays = 366
	// SalesReportDefaultDays is the range when none is given.
	SalesReportDefaultDays = 30
	// SalesReportTopLimit is how many sellers and products the top lists hold.
	SalesReportTopLimit = 10
	// SalesReportDateLayout is the YYYY-MM-DD form of report dates.
	SalesReportDateLayout = "2006-01-02"
)

// SalesWindow is the UTC half-open interval [From, To) a report covers:
// Bangkok midnight of the first day to Bangkok midnight after the last.
type SalesWindow struct {
	From time.Time
	To   time.Time
}

// AdminSalesReport is the platform sales dashboard for a range of Bangkok
// calendar days.
type AdminSalesReport struct {
	From        string            `json:"from"`
	To          string            `json:"to"`
	Timezone    string            `json:"timezone"`
	Totals      SalesTotals       `json:"totals"`
	Daily       []SalesDay        `json:"daily"`
	TopSellers  []SalesTopSeller  `json:"top_sellers"`
	TopProducts []SalesTopProduct `json:"top_products"`
	Commission  SalesCommission   `json:"commission"`
	// ShopReturns lists the shops whose orders paid in the range came back
	// the most, most returned units first.
	ShopReturns []SalesShopReturns `json:"shop_returns"`
	// CancelReasons splits Totals.CancelledOrders by reason, the most common
	// first.
	CancelReasons []CancelReasonOrders `json:"cancel_reasons"`
	Points        SalesPoints          `json:"points"`
}

// SalesPoints is what happened to loyalty points in the range, and what the
// platform still has to pay for now. A point is worth one baht. Points of
// deleted accounts are gone with the account.
type SalesPoints struct {
	// Earned points were given for delivered orders; TakenBack is how many of
	// those a refund took away again.
	Earned    int64 `json:"earned"`
	TakenBack int64 `json:"taken_back"`
	// Spent points paid for checkouts; GivenBack is how many came back because
	// the checkout was never paid or its order was refunded.
	Spent     int64 `json:"spent"`
	GivenBack int64 `json:"given_back"`
	// Expired points ran out unused.
	Expired int64 `json:"expired"`
	// Outstanding points can be spent now, whatever the range; Owed ones were
	// spent before their order was refunded, and the next points pay them.
	Outstanding int64 `json:"outstanding"`
	Owed        int64 `json:"owed"`
}

// SalesTotals sums the report's days.
type SalesTotals struct {
	GMVSatang          int64 `json:"gmv_satang"`
	Orders             int64 `json:"orders"`
	Units              int64 `json:"units"`
	AverageOrderSatang int64 `json:"average_order_satang"`
	CommissionSatang   int64 `json:"commission_satang"`
	RefundsSatang      int64 `json:"refunds_satang"`
	RefundCount        int64 `json:"refund_count"`
	CancelledOrders    int64 `json:"cancelled_orders"`
	// UnitsReturned counts units of orders paid in the range that came back
	// in returns not declined or cancelled (every shop, not only the list).
	UnitsReturned int64 `json:"units_returned"`
}

// SalesDay is one Bangkok calendar day of the report. Days without activity
// are present with zeros.
type SalesDay struct {
	Date             string `json:"date"`
	GMVSatang        int64  `json:"gmv_satang"`
	Orders           int64  `json:"orders"`
	Units            int64  `json:"units"`
	CommissionSatang int64  `json:"commission_satang"`
	RefundsSatang    int64  `json:"refunds_satang"`
	RefundCount      int64  `json:"refund_count"`
	CancelledOrders  int64  `json:"cancelled_orders"`
}

// SalesShopReturns is one shop's returns for the range: of the units in its
// orders paid in the range (refunded ones included), how many came back in
// returns that were not declined or cancelled.
type SalesShopReturns struct {
	SellerID      ID     `json:"seller_id"`
	SellerName    string `json:"seller_name"`
	UnitsSold     int64  `json:"units_sold"`
	UnitsReturned int64  `json:"units_returned"`
	// ReturnRateBps is returned units per 10,000 sold, rounded half up.
	ReturnRateBps int64 `json:"return_rate_bps"`
}

// SalesTopSeller ranks a shop by paid order value in the range.
type SalesTopSeller struct {
	SellerID   ID     `json:"seller_id"`
	SellerName string `json:"seller_name"`
	GMVSatang  int64  `json:"gmv_satang"`
	Orders     int64  `json:"orders"`
	Units      int64  `json:"units"`
}

// SalesTopProduct ranks a product by its line sales (price times quantity,
// before order discounts) in the range.
type SalesTopProduct struct {
	ProductID   ID     `json:"product_id"`
	Name        string `json:"name"`
	SellerName  string `json:"seller_name"`
	SalesSatang int64  `json:"sales_satang"`
	Units       int64  `json:"units"`
	Orders      int64  `json:"orders"`
}

// SalesCommission is the platform commission booked in the payout ledger:
// sale commissions (booked on delivery) less refund reversals.
type SalesCommission struct {
	SalesSatang     int64 `json:"sales_satang"`
	ReversalsSatang int64 `json:"reversals_satang"`
	NetSatang       int64 `json:"net_satang"`
}

// SalesOrderDay is the paid order activity of one day.
type SalesOrderDay struct {
	Date      string
	GMVSatang int64
	Orders    int64
	Units     int64
}

// SalesRefundDay is the completed refunds of one day.
type SalesRefundDay struct {
	Date         string
	AmountSatang int64
	Count        int64
}

// SalesCountDay is a count for one day.
type SalesCountDay struct {
	Date  string
	Count int64
}

// SalesCommissionDay is the ledger commission of one day; reversals are
// negative.
type SalesCommissionDay struct {
	Date            string
	SalesSatang     int64
	ReversalsSatang int64
}
