package usecase

import (
	"bytes"
	"context"
	"encoding/csv"
	"errors"
	"slices"
	"strconv"
	"strings"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// updateColumns are the titles of the downloaded file. stock_before is the
// stock at the time of the download: it tells a changed number from an old
// one. The name columns only help the seller and are not read back.
var (
	updateColumns = []string{"product_id", "variant_id", "price", "stock", "stock_before"}
	updateTitles  = []string{"product_id", "variant_id", "name", "variant", "price", "stock", "stock_before"}
	updateHeaders = map[string]string{}
)

func init() {
	for _, column := range updateColumns {
		updateHeaders[column] = column
	}
}

// ProductUpdateFileUsecase changes prices and stock of many products at once
// from a CSV file the seller downloaded and edited.
type ProductUpdateFileUsecase struct {
	imports  domain.ProductImportRepository
	products domain.ProductRepository
	outbox   domain.NotificationOutboxRepository
	tx       domain.TransactionManager
}

// NewProductUpdateFileUsecase needs the stored products, without flash sale
// prices.
func NewProductUpdateFileUsecase(
	imports domain.ProductImportRepository,
	products domain.ProductRepository,
	outbox domain.NotificationOutboxRepository,
	tx domain.TransactionManager,
) *ProductUpdateFileUsecase {
	return &ProductUpdateFileUsecase{imports: imports, products: products, outbox: outbox, tx: tx}
}

// Export writes one line per product, or per variant of a product with
// variants. The byte order mark makes Excel read Thai text correctly.
func (u *ProductUpdateFileUsecase) Export(ctx context.Context, sellerID model.ID) ([]byte, error) {
	products, err := u.products.FindBySeller(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	var file bytes.Buffer
	file.WriteString("\ufeff")
	writer := csv.NewWriter(&file)
	line := func(product *model.Product, variantID, variantName string, satang int64, stock int) {
		amount := strconv.Itoa(stock)
		_ = writer.Write([]string{
			product.ID.Hex(), variantID, plainCell(product.Name), plainCell(variantName),
			strconv.FormatFloat(satangToBaht(satang), 'f', 2, 64), amount, amount,
		})
	}
	_ = writer.Write(updateTitles)
	for i := range products {
		product := &products[i]
		if len(product.Variants) == 0 {
			line(product, "", "", product.PriceSatang, product.Stock)
		}
		for _, variant := range product.Variants {
			line(product, variant.ID, variant.Name, variantSatang(variant), variant.Stock)
		}
	}
	writer.Flush()
	return file.Bytes(), writer.Error()
}

// plainCell keeps a spreadsheet from running a name as a formula.
func plainCell(text string) string {
	if text != "" && strings.ContainsRune("=+-@\t\r", rune(text[0])) {
		return "'" + text
	}
	return text
}

func variantSatang(variant model.ProductVariant) int64 {
	if variant.PriceSatang == 0 && variant.Price > 0 {
		if satang, err := bahtToSatang(variant.Price); err == nil {
			return satang
		}
	}
	return variant.PriceSatang
}

type updateRow struct {
	row         int
	productID   model.ID
	variantID   string
	priceSatang int64
	stock       int
	stockBefore int
}

// Apply shows what the file would change and, unless it is a dry run,
// changes it: all lines without a refused cell or, on a failure, none. A line
// only changes the stock when its number was edited and nothing was sold or
// restocked since the download, so a file sent twice changes nothing twice.
func (u *ProductUpdateFileUsecase) Apply(
	ctx context.Context,
	sellerID model.ID,
	req model.ProductImportRequest,
) (*model.ProductUpdateResult, error) {
	rows, read, err := readProductUpdate(req.CSV)
	if err != nil {
		return nil, err
	}
	if req.DryRun {
		result, _, err := u.changes(ctx, sellerID, rows, *read)
		if err != nil {
			return nil, err
		}
		result.DryRun = true
		return result, nil
	}
	var result *model.ProductUpdateResult
	err = u.tx.WithinTransaction(ctx, func(ctx context.Context) error {
		if err := u.imports.LockImports(ctx, sellerID); err != nil {
			return err
		}
		var changed []changedProduct
		var err error
		if result, changed, err = u.changes(ctx, sellerID, rows, *read); err != nil {
			return err
		}
		for _, product := range changed {
			updated, err := u.products.Update(ctx, product.after.ID, sellerID, product.after)
			if err != nil {
				return err
			}
			if !updated {
				return domain.ErrProductNotOwned
			}
			if err := enqueuePriceDrop(ctx, u.outbox, &product.before, product.after); err != nil {
				return err
			}
		}
		result.Updated = len(result.Changes)
		return nil
	})
	if err != nil {
		return nil, err
	}
	return result, nil
}

type changedProduct struct{ before, after model.Product }

// changes compares the rows with the shop's products as they are now.
func (u *ProductUpdateFileUsecase) changes(
	ctx context.Context,
	sellerID model.ID,
	rows []updateRow,
	read model.ProductUpdateResult,
) (*model.ProductUpdateResult, []changedProduct, error) {
	stored, err := u.products.FindBySeller(ctx, sellerID)
	if err != nil {
		return nil, nil, err
	}
	position := make(map[model.ID]int, len(stored))
	for i := range stored {
		position[stored[i].ID] = i
	}
	result := read
	result.Changes = []model.ProductUpdateChange{}
	result.Errors = slices.Clone(read.Errors)
	edited := map[int]*model.Product{}
	var order []int
	for _, row := range rows {
		at, ok := position[row.productID]
		if !ok {
			result.Errors = append(result.Errors, importError(row.row, "product_id", model.UpdateCodeUnknownProduct, row.productID.Hex()))
			continue
		}
		after := edited[at]
		if after == nil {
			copied := stored[at]
			copied.Variants = slices.Clone(copied.Variants)
			after = &copied
		}
		change, refused := changeOf(after, row)
		if refused != nil {
			result.Errors = append(result.Errors, *refused)
			continue
		}
		if change == nil {
			continue
		}
		if edited[at] == nil {
			edited[at] = after
			order = append(order, at)
		}
		result.Changes = append(result.Changes, *change)
	}
	slices.SortStableFunc(result.Errors, func(a, b model.ProductImportError) int { return a.Row - b.Row })
	changed := make([]changedProduct, len(order))
	for i, at := range order {
		sumVariants(edited[at])
		changed[i] = changedProduct{before: stored[at], after: *edited[at]}
	}
	return &result, changed, nil
}

// changeOf edits the product as the row says. It returns neither a change nor
// a refusal when the row matches the product.
func changeOf(product *model.Product, row updateRow) (*model.ProductUpdateChange, *model.ProductImportError) {
	index := slices.IndexFunc(product.Variants, func(v model.ProductVariant) bool { return v.ID == row.variantID })
	if (row.variantID == "") != (len(product.Variants) == 0) || (row.variantID != "" && index < 0) {
		refused := importError(row.row, "variant_id", model.UpdateCodeUnknownProduct, row.variantID)
		return nil, &refused
	}
	change := model.ProductUpdateChange{
		Row: row.row, ProductID: product.ID, Name: product.Name,
		OldPriceSatang: product.PriceSatang, OldStock: product.Stock,
	}
	if index >= 0 {
		variant := product.Variants[index]
		change.VariantName, change.OldPriceSatang, change.OldStock = variant.Name, variantSatang(variant), variant.Stock
	}
	change.NewPriceSatang, change.NewStock = row.priceSatang, change.OldStock
	if row.stock != row.stockBefore && row.stock != change.OldStock {
		if change.OldStock != row.stockBefore {
			refused := importError(row.row, "stock", model.UpdateCodeStockChanged, strconv.Itoa(change.OldStock))
			return nil, &refused
		}
		change.NewStock = row.stock
	}
	if change.NewPriceSatang == change.OldPriceSatang && change.NewStock == change.OldStock {
		return nil, nil
	}
	price := satangToBaht(change.NewPriceSatang)
	if index >= 0 {
		variant := &product.Variants[index]
		variant.Price, variant.PriceSatang, variant.Stock = price, change.NewPriceSatang, change.NewStock
	} else {
		product.Price, product.PriceSatang, product.Stock = price, change.NewPriceSatang, change.NewStock
	}
	return &change, nil
}

// sumVariants sets the product's price and stock from its active variants,
// as saving the product form does.
func sumVariants(product *model.Product) {
	if len(product.Variants) == 0 {
		return
	}
	stock, lowest := 0, int64(0)
	for _, variant := range product.Variants {
		if !variant.Active {
			continue
		}
		stock += variant.Stock
		if satang := variantSatang(variant); lowest == 0 || satang < lowest {
			lowest = satang
		}
	}
	product.Stock = stock
	if lowest > 0 {
		product.PriceSatang, product.Price = lowest, satangToBaht(lowest)
	}
}

// readProductUpdate reads the rows of an edited file and refuses single cells.
func readProductUpdate(text string) ([]updateRow, *model.ProductUpdateResult, error) {
	result := &model.ProductUpdateResult{Changes: []model.ProductUpdateChange{}, Errors: []model.ProductImportError{}}
	rows := []updateRow{}
	seen := map[string]bool{}
	count, err := readCSVRows(text, updateHeaders, len(updateColumns), model.ProductUpdateMaxRows,
		func(line int, cell func(string) string) {
			row := updateRow{row: line, variantID: cell("variant_id")}
			before := len(result.Errors)
			refuse := func(column, code string) {
				result.Errors = append(result.Errors, importError(line, column, code, cell(column)))
			}
			id, err := model.IDFromHex(cell("product_id"))
			if err != nil {
				refuse("product_id", model.UpdateCodeUnknownProduct)
			}
			row.productID = id
			if key := id.Hex() + ":" + row.variantID; err == nil {
				if seen[key] {
					refuse("product_id", model.ImportCodeDuplicateInFile)
				}
				seen[key] = true
			}
			var ok bool
			if row.priceSatang, ok = importPriceSatang(cell("price")); !ok {
				refuse("price", model.ImportCodeInvalidPrice)
			}
			if row.stock, ok = importStockAmount(cell("stock")); !ok {
				refuse("stock", model.ImportCodeInvalidStock)
			}
			if row.stockBefore, ok = importStockAmount(cell("stock_before")); !ok {
				refuse("stock_before", model.ImportCodeInvalidStock)
			}
			if len(result.Errors) == before {
				rows = append(rows, row)
			}
		})
	if errors.Is(err, domain.ErrImportColumns) {
		return nil, nil, domain.ErrUpdateColumns
	}
	if errors.Is(err, domain.ErrImportTooManyRows) {
		return nil, nil, domain.ErrUpdateTooManyRows
	}
	if err != nil {
		return nil, nil, err
	}
	result.Rows = count
	return rows, result, nil
}

func importStockAmount(value string) (int, bool) {
	if !importStock.MatchString(value) {
		return 0, false
	}
	stock, err := strconv.Atoi(strings.ReplaceAll(value, ",", ""))
	return stock, err == nil && stock <= 1_000_000
}
