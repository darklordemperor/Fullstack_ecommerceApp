package usecase

import (
	"errors"
	"fmt"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

const importHeader = "name,description,category,price,stock\n"

func TestReadProductImportReadsWhatSpreadsheetsWrite(t *testing.T) {
	files := map[string]string{
		"excel with a byte order mark": "\ufeffName,Description,Category,Price,Stock\r\nLamp,Warm light,electronics,\"1,299.50\",12\r\n",
		"semicolons, other order":      "stock;price;category;name;description\n12;฿1299.50;Electronics;Lamp;Warm light\n",
		"pasted from a sheet, Thai":    "ชื่อสินค้า\tรายละเอียด\tหมวดหมู่\tราคา\tสต็อก\nLamp\tWarm light\tอิเล็กทรอนิกส์\t1299.5\t12\n",
		"extra column":                 "sku,name,description,category,price,stock\nA1,Lamp,Warm light,Electronics,1299.50,12\n",
	}
	want := model.ProductImportRow{
		Row: 2, Name: "Lamp", Description: "Warm light", Category: "Electronics", PriceSatang: 129_950, Stock: 12,
	}
	for name, file := range files {
		t.Run(name, func(t *testing.T) {
			result, err := readProductImport(file, model.DefaultProductCategories().Items)
			if err != nil {
				t.Fatal(err)
			}
			if len(result.Errors) != 0 || len(result.Products) != 1 || result.Products[0] != want {
				t.Fatalf("got %+v", result)
			}
		})
	}
}

func TestReadProductImportNamesEveryRefusedCell(t *testing.T) {
	result, err := readProductImport(importHeader+
		"Lamp,\"Two\nlines\",Electronics,100,1\n"+ // spreadsheet line 2
		"\n"+ // 3
		",,,,\n"+ // 4
		"lamp,Same name,Food,100,1\n"+ // 5
		",No name,Toys,\"12,50\",-1\n"+ // 6
		"Cup,Too cheap,Food,0.99,1.5\n"+ // 7
		"Short\n"+ // 8
		"Pen,"+strings.Repeat("ก", model.ProductImportMaxDescription+1)+",Beauty,1e3,1000001\n", // 9
		model.DefaultProductCategories().Items)
	if err != nil {
		t.Fatal(err)
	}
	if result.Rows != 6 || len(result.Products) != 1 || result.Products[0].Description != "Two\nlines" {
		t.Fatalf("rows %d, products %+v", result.Rows, result.Products)
	}
	got := make([]string, len(result.Errors))
	for i, e := range result.Errors {
		got[i] = fmt.Sprintf("%d %s %s", e.Row, e.Column, e.Code)
	}
	want := []string{
		"5 name duplicate_in_file",
		"6 name required", "6 category unknown_category", "6 price invalid_price", "6 stock invalid_stock",
		"7 price invalid_price", "7 stock invalid_stock",
		"8 description required", "8 category required", "8 price invalid_price", "8 stock invalid_stock",
		"9 description too_long", "9 price invalid_price", "9 stock invalid_stock",
	}
	if strings.Join(got, "\n") != strings.Join(want, "\n") {
		t.Fatalf("got\n%s\nwant\n%s", strings.Join(got, "\n"), strings.Join(want, "\n"))
	}
	if shown := []rune(result.Errors[11].Value); len(shown) != importValueShown+1 {
		t.Fatalf("a long value is shortened, got %d characters", len(shown))
	}
}

func TestReadProductImportRefusesUnusableFiles(t *testing.T) {
	var full strings.Builder
	full.WriteString(importHeader)
	for i := range model.ProductImportMaxRows {
		fmt.Fprintf(&full, "Item %d,Text,Food,10,1\n", i)
	}
	if result, err := readProductImport(full.String(), model.DefaultProductCategories().Items); err != nil || len(result.Products) != model.ProductImportMaxRows {
		t.Fatalf("a full file is accepted, got %v", err)
	}
	for name, test := range map[string]struct {
		file string
		want error
	}{
		"nothing":       {"", domain.ErrImportEmpty},
		"only titles":   {importHeader, domain.ErrImportEmpty},
		"no price":      {"name,description,category,stock\nA,B,Food,1\n", domain.ErrImportColumns},
		"other charset": {importHeader + "\xc3\xc1,B,Food,1,1\n", domain.ErrImportUnreadable},
		"a spreadsheet": {"PK\x03\x04\x00\x00", domain.ErrImportUnreadable},
		"open quote":    {importHeader + "\"A,B,Food,1,1\n", domain.ErrImportUnreadable},
		"too many":      {full.String() + "One more,Text,Food,10,1\n", domain.ErrImportTooManyRows},
	} {
		if _, err := readProductImport(test.file, model.DefaultProductCategories().Items); !errors.Is(err, test.want) {
			t.Errorf("%s: got %v, want %v", name, err, test.want)
		}
	}
}
