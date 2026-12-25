package usecase

import (
	"errors"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestCheckedCategoriesKeepCodesAndNameNewOnes(t *testing.T) {
	known := model.DefaultProductCategories().Items
	clothing := model.ProductCategory{Code: "Fashion", NameEN: " Clothing ", NameTH: "เสื้อผ้า"}
	items, err := checkedCategories(known, []model.ProductCategory{
		clothing, known[0],
		{NameEN: "Home  &  Living", NameTH: "บ้าน"},
		{NameEN: "fashion", NameTH: "แฟชั่น"},
	})
	if err != nil {
		t.Fatal(err)
	}
	want := []model.ProductCategory{
		{Code: "Fashion", NameEN: "Clothing", NameTH: "เสื้อผ้า"}, known[0],
		{Code: "Home & Living", NameEN: "Home & Living", NameTH: "บ้าน"},
		// "Fashion" still marks the products of the renamed category.
		{Code: "fashion 2", NameEN: "fashion", NameTH: "แฟชั่น"},
	}
	for i := range want {
		if items[i] != want[i] {
			t.Errorf("item %d = %+v, want %+v", i, items[i], want[i])
		}
	}
	if removed := removedCategoryCodes(known, items); strings.Join(removed, ",") != "Food,Sports,Beauty" {
		t.Errorf("removed = %q", removed)
	}
}

func TestCheckedCategoriesRefuseBadLists(t *testing.T) {
	known := model.DefaultProductCategories().Items
	named := func(english, thai string) []model.ProductCategory {
		return []model.ProductCategory{known[0], {NameEN: english, NameTH: thai}}
	}
	for name, items := range map[string][]model.ProductCategory{
		"empty list":     {},
		"no Thai name":   named("Toys", " "),
		"too long":       named(strings.Repeat("a", model.ProductCategoryMaxName+1), "ของเล่น"),
		"name used":      named("electronics", "ของเล่น"),
		"the All filter": named("all", "ทั้งหมด"),
		"unknown code":   {{Code: "Toys", NameEN: "Toys", NameTH: "ของเล่น"}},
		"code twice":     {known[0], {Code: known[0].Code, NameEN: "Gadgets", NameTH: "แกดเจ็ต"}},
		"too many":       make([]model.ProductCategory, model.ProductCategoryMax+1),
	} {
		if _, err := checkedCategories(known, items); !errors.Is(err, domain.ErrInvalidCategories) {
			t.Errorf("%s: error = %v", name, err)
		}
	}
}

func TestImportCategoriesFindRenamedOnesByEitherName(t *testing.T) {
	codes := importCategories([]model.ProductCategory{{Code: "Fashion", NameEN: "Clothing", NameTH: "เสื้อผ้า"}})
	for _, name := range []string{"fashion", "clothing", "เสื้อผ้า"} {
		if codes[name] != "Fashion" {
			t.Errorf("%q = %q", name, codes[name])
		}
	}
}
