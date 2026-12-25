package usecase

import (
	"encoding/csv"
	"errors"
	"io"
	"regexp"
	"strconv"
	"strings"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

const importValueShown = 60

var (
	importColumns = []string{"name", "description", "category", "price", "stock"}

	importHeaders = map[string]string{
		"ชื่อสินค้า": "name", "ชื่อ": "name", "รายละเอียด": "description", "หมวดหมู่": "category",
		"ราคา": "price", "สต็อก": "stock", "จำนวน": "stock",
	}

	// A comma counts only between groups of three digits: 12,50 is not 1250.
	importPrice = regexp.MustCompile(`^(\d{1,7}|\d{1,3}(,\d{3})+)(\.\d{1,2})?$`)
	importStock = regexp.MustCompile(`^(\d{1,7}|\d{1,3}(,\d{3})+)$`)
)

func init() {
	for _, column := range importColumns {
		importHeaders[column] = column
	}
}

// importCategories finds a category's code by its name in either language, or
// by the code itself, in lower case. Names win over the code of a renamed one.
func importCategories(known []model.ProductCategory) map[string]string {
	codes := make(map[string]string, 3*len(known))
	for _, category := range known {
		codes[strings.ToLower(category.Code)] = category.Code
	}
	for _, category := range known {
		codes[strings.ToLower(category.NameEN)] = category.Code
		codes[strings.ToLower(category.NameTH)] = category.Code
	}
	return codes
}

// readProductImport reads the rows of a CSV file and refuses single cells. An
// error means that the file as a whole cannot be used.
func readProductImport(text string, known []model.ProductCategory) (*model.ProductImportResult, error) {
	categories := importCategories(known)
	result := &model.ProductImportResult{Products: []model.ProductImportRow{}, Errors: []model.ProductImportError{}}
	names := map[string]bool{}
	rows, err := readCSVRows(text, importHeaders, len(importColumns), model.ProductImportMaxRows,
		func(row int, cell func(string) string) {
			product, refused := readImportRow(row, cell, names, categories)
			if len(refused) > 0 {
				result.Errors = append(result.Errors, refused...)
				return
			}
			result.Products = append(result.Products, product)
		})
	if err != nil {
		return nil, err
	}
	result.Rows = rows
	return result, nil
}

// readCSVRows calls read for every row that is not empty, with its line in a
// spreadsheet and its cells by column. headers maps the titles in lower case
// to columns, all of which the file must have.
func readCSVRows(
	text string,
	headers map[string]string,
	columns, maxRows int,
	read func(row int, cell func(column string) string),
) (int, error) {
	text = strings.TrimPrefix(text, "\ufeff")
	if !utf8.ValidString(text) || strings.ContainsRune(text, 0) {
		return 0, domain.ErrImportUnreadable
	}
	reader := csv.NewReader(strings.NewReader(text))
	reader.Comma = importSeparator(text)
	reader.FieldsPerRecord = -1
	reader.TrimLeadingSpace = true

	header, err := reader.Read()
	if errors.Is(err, io.EOF) {
		return 0, domain.ErrImportEmpty
	}
	if err != nil {
		return 0, domain.ErrImportUnreadable
	}
	position := map[string]int{}
	for i, title := range header {
		if column, ok := headers[strings.ToLower(strings.TrimSpace(title))]; ok {
			if _, seen := position[column]; !seen {
				position[column] = i
			}
		}
	}
	if len(position) != columns {
		return 0, domain.ErrImportColumns
	}

	rows := 0
	row, nextLine := 1, lineAfter(reader, header)
	for {
		record, err := reader.Read()
		if errors.Is(err, io.EOF) {
			break
		}
		if err != nil {
			return 0, domain.ErrImportUnreadable
		}
		// The reader skips empty lines, a spreadsheet counts them.
		line, _ := reader.FieldPos(0)
		row += 1 + line - nextLine
		nextLine = lineAfter(reader, record)
		if strings.TrimSpace(strings.Join(record, "")) == "" {
			continue
		}
		if rows++; rows > maxRows {
			return 0, domain.ErrImportTooManyRows
		}
		read(row, func(column string) string {
			if i := position[column]; i < len(record) {
				return strings.TrimSpace(record[i])
			}
			return ""
		})
	}
	if rows == 0 {
		return 0, domain.ErrImportEmpty
	}
	return rows, nil
}

func readImportRow(
	row int,
	cell func(string) string,
	names map[string]bool,
	categories map[string]string,
) (model.ProductImportRow, []model.ProductImportError) {
	var refused []model.ProductImportError
	refuse := func(column, code string) {
		refused = append(refused, importError(row, column, code, cell(column)))
	}
	text := func(column string, longest int) string {
		value := cell(column)
		if value == "" {
			refuse(column, model.ImportCodeRequired)
		} else if utf8.RuneCountInString(value) > longest {
			refuse(column, model.ImportCodeTooLong)
		}
		return value
	}

	product := model.ProductImportRow{Row: row}
	product.Name = text("name", model.ProductImportMaxName)
	if key := strings.ToLower(product.Name); key != "" {
		if names[key] {
			refuse("name", model.ImportCodeDuplicateInFile)
		}
		names[key] = true
	}
	product.Description = text("description", model.ProductImportMaxDescription)
	if category, ok := categories[strings.ToLower(cell("category"))]; ok {
		product.Category = category
	} else if cell("category") == "" {
		refuse("category", model.ImportCodeRequired)
	} else {
		refuse("category", model.ImportCodeUnknownCategory)
	}
	price, ok := importPriceSatang(cell("price"))
	if !ok {
		refuse("price", model.ImportCodeInvalidPrice)
	}
	product.PriceSatang = price
	if product.Stock, ok = importStockAmount(cell("stock")); !ok {
		refuse("stock", model.ImportCodeInvalidStock)
	}
	return product, refused
}

func importPriceSatang(value string) (int64, bool) {
	value = strings.TrimSpace(strings.TrimPrefix(value, "฿"))
	if !importPrice.MatchString(value) {
		return 0, false
	}
	baht, err := strconv.ParseFloat(strings.ReplaceAll(value, ",", ""), 64)
	if err != nil {
		return 0, false
	}
	satang, err := bahtToSatang(baht)
	return satang, err == nil && satang >= model.ProductMinPriceSatang && satang <= model.ProductMaxPriceSatang
}

func importError(row int, column, code, value string) model.ProductImportError {
	if shown := []rune(value); len(shown) > importValueShown {
		value = string(shown[:importValueShown]) + "…"
	}
	return model.ProductImportError{Row: row, Column: column, Code: code, Value: value}
}

// importSeparator is the comma, or what the program that wrote the file used
// instead: a semicolon in some countries, a tab when copied from a sheet.
func importSeparator(text string) rune {
	header, _, _ := strings.Cut(text, "\n")
	best, most := ',', strings.Count(header, ",")
	for _, separator := range ";\t" {
		if n := strings.Count(header, string(separator)); n > most {
			best, most = separator, n
		}
	}
	return best
}

// lineAfter is the line of the file that follows the record just read, which
// spans several lines when a cell does.
func lineAfter(reader *csv.Reader, record []string) int {
	last := len(record) - 1
	line, _ := reader.FieldPos(last)
	return line + strings.Count(record[last], "\n") + 1
}
