package model

import (
	"strings"
	"unicode/utf8"
)

const (
	ProductMaxSpecifications    = 20
	SpecificationNameMaxLength  = 40
	SpecificationValueMaxLength = 120
	SizeTableMaxColumns         = 8
	SizeTableMaxRows            = 30
	SizeTableCellMaxLength      = 30
)

// ProductSpecification is one fact about a product, such as its material.
type ProductSpecification struct {
	Name  string `json:"name"`
	Value string `json:"value"`
}

// SizeTable lists the measurements of each size; the first column names it.
type SizeTable struct {
	Columns []string   `json:"columns"`
	Rows    [][]string `json:"rows"`
}

// CleanSpecifications trims the facts; false when one is empty, too long or
// named twice, or there are too many.
func CleanSpecifications(specifications []ProductSpecification) ([]ProductSpecification, bool) {
	if len(specifications) > ProductMaxSpecifications {
		return nil, false
	}
	names := make(map[string]bool, len(specifications))
	clean := make([]ProductSpecification, 0, len(specifications))
	for _, item := range specifications {
		item.Name, item.Value = strings.TrimSpace(item.Name), strings.TrimSpace(item.Value)
		name := strings.ToLower(item.Name)
		if names[name] || !detailFits(item.Name, SpecificationNameMaxLength) ||
			!detailFits(item.Value, SpecificationValueMaxLength) {
			return nil, false
		}
		names[name] = true
		clean = append(clean, item)
	}
	return clean, true
}

// Clean trims the table; nil without columns and rows, false when it has the
// wrong shape. Only measurements may be empty, never a title or a size.
func (t SizeTable) Clean() (*SizeTable, bool) {
	if len(t.Columns) == 0 && len(t.Rows) == 0 {
		return nil, true
	}
	if len(t.Columns) < 2 || len(t.Columns) > SizeTableMaxColumns ||
		len(t.Rows) == 0 || len(t.Rows) > SizeTableMaxRows {
		return nil, false
	}
	clean := &SizeTable{Columns: make([]string, len(t.Columns)), Rows: make([][]string, len(t.Rows))}
	for i, title := range t.Columns {
		clean.Columns[i] = strings.TrimSpace(title)
		if !detailFits(clean.Columns[i], SizeTableCellMaxLength) {
			return nil, false
		}
	}
	for i, row := range t.Rows {
		if len(row) != len(t.Columns) {
			return nil, false
		}
		clean.Rows[i] = make([]string, len(row))
		for j, cell := range row {
			cell = strings.TrimSpace(cell)
			if (j == 0 && cell == "") || utf8.RuneCountInString(cell) > SizeTableCellMaxLength {
				return nil, false
			}
			clean.Rows[i][j] = cell
		}
	}
	return clean, true
}

func detailFits(text string, limit int) bool {
	return text != "" && utf8.RuneCountInString(text) <= limit
}
