package usecase

import (
	"context"
	"slices"
	"strconv"
	"strings"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// ProductCategoryUsecase reads the categories shoppers filter by.
type ProductCategoryUsecase struct {
	categories domain.ProductCategoryRepository
}

func NewProductCategoryUsecase(categories domain.ProductCategoryRepository) *ProductCategoryUsecase {
	return &ProductCategoryUsecase{categories: categories}
}

func (u *ProductCategoryUsecase) List(ctx context.Context) (model.ProductCategoryList, error) {
	return u.categories.Get(ctx)
}

// WithCategories lets admins change the product categories.
func (u *AdminUsecase) WithCategories(categories domain.ProductCategoryRepository) *AdminUsecase {
	u.categories = categories
	return u
}

// SaveCategoriesAs replaces the whole list, in the order given. An item
// without a code is new and gets one; a code that is left out is removed,
// which is refused while a product uses it. Audited.
func (u *AdminUsecase) SaveCategoriesAs(
	ctx context.Context,
	actor model.AdminActor,
	list model.ProductCategoryList,
) (*model.ProductCategoryList, error) {
	before, err := u.categories.Get(ctx)
	if err != nil {
		return nil, err
	}
	if before.Version != list.Version {
		return nil, domain.ErrCategoriesChanged
	}
	items, err := checkedCategories(before.Items, list.Items)
	if err != nil {
		return nil, err
	}
	removed := removedCategoryCodes(before.Items, items)
	err = u.auditMutation(
		ctx, actor, "categories.changed", "product_categories", model.ID(""),
		map[string]string{
			"before": categoryNames(before.Items), "after": categoryNames(items),
			"version": strconv.FormatInt(before.Version+1, 10),
		},
		func(writeCtx context.Context) error {
			if len(removed) > 0 {
				inUse, err := u.categories.InUse(writeCtx, removed)
				if err != nil {
					return err
				}
				if inUse {
					return domain.ErrCategoryInUse
				}
			}
			saved, err := u.categories.Save(writeCtx, before.Version, items)
			if err != nil {
				return err
			}
			if !saved {
				return domain.ErrCategoriesChanged
			}
			return nil
		},
	)
	if err != nil {
		return nil, err
	}
	return &model.ProductCategoryList{Version: before.Version + 1, Items: items}, nil
}

// checkedCategories trims the names, refuses bad or repeated ones and gives
// new categories a code.
func checkedCategories(known, items []model.ProductCategory) ([]model.ProductCategory, error) {
	if len(items) == 0 || len(items) > model.ProductCategoryMax {
		return nil, domain.ErrInvalidCategories
	}
	knownCodes := map[string]bool{}
	taken := map[string]bool{strings.ToLower(model.ProductCategoryAll): true}
	for _, item := range known {
		knownCodes[item.Code] = true
		taken[strings.ToLower(item.Code)] = true
	}
	names := map[string]bool{"en:" + strings.ToLower(model.ProductCategoryAll): true}
	used := map[string]bool{}
	checked := make([]model.ProductCategory, 0, len(items))
	for _, item := range items {
		item.NameEN = strings.Join(strings.Fields(item.NameEN), " ")
		item.NameTH = strings.Join(strings.Fields(item.NameTH), " ")
		english, thai := "en:"+strings.ToLower(item.NameEN), "th:"+strings.ToLower(item.NameTH)
		if !validCategoryName(item.NameEN) || !validCategoryName(item.NameTH) || names[english] || names[thai] {
			return nil, domain.ErrInvalidCategories
		}
		names[english], names[thai] = true, true
		if item.Code == "" {
			item.Code = newCategoryCode(item.NameEN, taken)
		} else if !knownCodes[item.Code] || used[item.Code] {
			return nil, domain.ErrInvalidCategories
		}
		used[item.Code] = true
		checked = append(checked, item)
	}
	return checked, nil
}

func validCategoryName(name string) bool {
	return name != "" && utf8.RuneCountInString(name) <= model.ProductCategoryMaxName
}

// newCategoryCode is the English name, which older apps show as it is, with a
// number when a renamed category already has it as its code.
func newCategoryCode(name string, taken map[string]bool) string {
	code := name
	for number := 2; taken[strings.ToLower(code)]; number++ {
		code = name + " " + strconv.Itoa(number)
	}
	taken[strings.ToLower(code)] = true
	return code
}

func removedCategoryCodes(before, after []model.ProductCategory) []string {
	var removed []string
	for _, item := range before {
		if !slices.ContainsFunc(after, func(kept model.ProductCategory) bool { return kept.Code == item.Code }) {
			removed = append(removed, item.Code)
		}
	}
	return removed
}

func categoryNames(items []model.ProductCategory) string {
	names := make([]string, 0, len(items))
	for _, item := range items {
		names = append(names, item.NameEN+" / "+item.NameTH)
	}
	return strings.Join(names, ", ")
}
