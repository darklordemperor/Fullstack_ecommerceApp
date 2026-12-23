package model

const (
	// ProductImportMaxRows is the most products one file may hold.
	ProductImportMaxRows = 200
	// ProductImportMaxName and ProductImportMaxDescription count characters.
	ProductImportMaxName        = 200
	ProductImportMaxDescription = 5000
)

// ProductCategories are the categories shoppers can filter by. Files must use
// one of these; the product form offers the same list.
var ProductCategories = []string{"Electronics", "Fashion", "Food", "Sports", "Beauty"}

// Why a cell of an import file was refused.
const (
	ImportCodeRequired        = "required"
	ImportCodeTooLong         = "too_long"
	ImportCodeUnknownCategory = "unknown_category"
	ImportCodeInvalidPrice    = "invalid_price"
	ImportCodeInvalidStock    = "invalid_stock"
	ImportCodeDuplicateInFile = "duplicate_in_file"
	ImportCodeAlreadyInShop   = "already_in_shop"
)

// ProductImportRequest is a CSV file as text. With DryRun nothing is stored.
type ProductImportRequest struct {
	CSV    string `json:"csv"`
	DryRun bool   `json:"dry_run"`
}

// ProductImportRow is a product read from the file. Row is its line in a
// spreadsheet, where the header is line 1.
type ProductImportRow struct {
	Row         int    `json:"row"`
	Name        string `json:"name"`
	Description string `json:"-"`
	Category    string `json:"category"`
	PriceSatang int64  `json:"price_satang"`
	Stock       int    `json:"stock"`
}

// ProductImportError is one refused cell.
type ProductImportError struct {
	Row    int    `json:"row"`
	Column string `json:"column"`
	Code   string `json:"code"`
	Value  string `json:"value"`
}

// ProductImportResult lists the rows that can be added, or were added, and
// every refused cell. Rows with a refused cell are never added.
type ProductImportResult struct {
	DryRun   bool                 `json:"dry_run"`
	Rows     int                  `json:"rows"`
	Created  int                  `json:"created"`
	Products []ProductImportRow   `json:"products"`
	Errors   []ProductImportError `json:"errors"`
}
