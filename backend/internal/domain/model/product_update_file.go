package model

// ProductUpdateMaxRows is the most products and variants one file may hold.
const ProductUpdateMaxRows = 1000

// Why a cell of an update file was refused, besides the import's codes.
const (
	// UpdateCodeUnknownProduct: the shop has no such product or variant.
	UpdateCodeUnknownProduct = "unknown_product"
	// UpdateCodeStockChanged: the stock is no longer what it was when the
	// file was downloaded, so the new number would undo sales.
	UpdateCodeStockChanged = "stock_changed"
)

// ProductUpdateChange is one product or variant whose price or stock differs.
type ProductUpdateChange struct {
	Row            int    `json:"row"`
	ProductID      ID     `json:"product_id"`
	Name           string `json:"name"`
	VariantName    string `json:"variant_name,omitempty"`
	OldPriceSatang int64  `json:"old_price_satang"`
	NewPriceSatang int64  `json:"new_price_satang"`
	OldStock       int    `json:"old_stock"`
	NewStock       int    `json:"new_stock"`
}

// ProductUpdateResult lists what a file would change, or has changed, and
// every refused cell. Rows with a refused cell change nothing.
type ProductUpdateResult struct {
	DryRun  bool                  `json:"dry_run"`
	Rows    int                   `json:"rows"`
	Updated int                   `json:"updated"`
	Changes []ProductUpdateChange `json:"changes"`
	Errors  []ProductImportError  `json:"errors"`
}
