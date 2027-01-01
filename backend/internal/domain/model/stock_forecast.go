package model

// StockForecastDays is how many days of sales the stock forecast looks back.
const StockForecastDays = 30

// StockForecast is about how long one product, or one of its variants, lasts
// at the pace it sold lately.
type StockForecast struct {
	ProductID   ID     `json:"product_id"`
	VariantID   string `json:"variant_id"`
	ProductName string `json:"product_name"`
	VariantName string `json:"variant_name"`
	Stock       int    `json:"stock"`
	// UnitsSold were paid for in the last SoldInDays days: StockForecastDays,
	// or fewer for a product that is newer than that.
	UnitsSold  int64 `json:"units_sold"`
	SoldInDays int   `json:"sold_in_days"`
	// DaysLeft is in whole days; 0 is sold out or gone within a day.
	DaysLeft int64 `json:"days_left"`
}

// SoldLine is how many units of a product, or one of its variants, sold.
type SoldLine struct {
	ProductID ID
	VariantID string
	Units     int64
}
