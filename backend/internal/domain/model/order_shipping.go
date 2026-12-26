package model

import "time"

// Limits of shipping many orders at once.
const (
	ShipOrdersMax      = 200
	ShipParcelMaxChars = 100
)

// Why an order of a shipping list was refused, besides ImportCodeRequired,
// ImportCodeTooLong and ImportCodeDuplicateInFile.
const (
	// ShipCodeUnknownOrder: no order of this shop has the number.
	ShipCodeUnknownOrder = "unknown_order"
	// ShipCodeNotWaiting: the order is unpaid, closed or already shipped.
	ShipCodeNotWaiting = "not_waiting"
	// ShipCodeRounded: a spreadsheet replaced a long number by 1.23E+15.
	ShipCodeRounded = "rounded_number"
)

// ShipOrdersRequest is POST /seller/orders/ship: a CSV file, or the parcels of
// orders chosen in the app. With DryRun nothing is stored.
type ShipOrdersRequest struct {
	CSV    string       `json:"csv"`
	Orders []ShipParcel `json:"orders"`
	DryRun bool         `json:"dry_run"`
}

type ShipParcel struct {
	OrderID        string `json:"order_id"`
	Carrier        string `json:"carrier"`
	TrackingNumber string `json:"tracking_number"`
}

// OrderToShip is a paid order that waits for its parcel.
type OrderToShip struct {
	OrderID   ID        `json:"order_id"`
	Recipient string    `json:"recipient"`
	Products  string    `json:"products"`
	OrderedAt time.Time `json:"ordered_at"`
}

// ShipOrderRow is an order that can be shipped, or was. Row is its line in a
// spreadsheet, or its place in the list, from 1.
type ShipOrderRow struct {
	Row            int    `json:"row"`
	OrderID        ID     `json:"order_id"`
	Recipient      string `json:"recipient"`
	Carrier        string `json:"carrier"`
	TrackingNumber string `json:"tracking_number"`
}

// ShipOrdersResult lists the orders that can be shipped, or were, and every
// refused cell. Orders with a refused cell stay as they are.
type ShipOrdersResult struct {
	DryRun  bool                 `json:"dry_run"`
	Rows    int                  `json:"rows"`
	Shipped int                  `json:"shipped"`
	Orders  []ShipOrderRow       `json:"orders"`
	Errors  []ProductImportError `json:"errors"`
}
