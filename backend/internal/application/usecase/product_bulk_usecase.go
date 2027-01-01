package usecase

import (
	"context"
	"slices"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// WithCategories lets a change of many products check the category it sets.
func (u *ProductUsecase) WithCategories(categories domain.ProductCategoryRepository) *ProductUsecase {
	u.categories = categories
	return u
}

// ChangeMany changes all the products or none, and returns how many were not
// that way already. Those stay untouched, so hiding a planned product again
// keeps its plan. Showing products tells the followers as showing one does.
func (u *ProductUsecase) ChangeMany(ctx context.Context, sellerID model.ID, change model.ProductBulkChange) (int, error) {
	if !change.Valid() {
		return 0, domain.ErrInvalidProductBulkChange
	}
	if change.Category != nil {
		known, err := u.categories.Get(ctx)
		if err != nil {
			return 0, err
		}
		if !slices.ContainsFunc(known.Items, func(c model.ProductCategory) bool { return c.Code == *change.Category }) {
			return 0, domain.ErrInvalidProductBulkChange
		}
	}
	wanted := make(map[model.ID]bool, len(change.ProductIDs))
	for _, id := range change.ProductIDs {
		wanted[id] = true
	}
	changed := 0
	err := u.inTransaction(ctx, func(ctx context.Context) error {
		products, err := u.stored.FindByIDs(ctx, change.ProductIDs)
		if err != nil {
			return err
		}
		ids, news := []model.ID{}, []*model.Product{}
		for i := range products {
			product := &products[i]
			if product.SellerID != sellerID {
				return domain.ErrProductNotOwned
			}
			if !wanted[product.ID] {
				continue
			}
			delete(wanted, product.ID)
			if !change.Changes(product) {
				continue
			}
			ids = append(ids, product.ID)
			if change.Hidden != nil && !*change.Hidden && (product.Unannounced || product.PublishAt != nil) {
				news = append(news, product)
			}
		}
		if len(wanted) > 0 {
			return domain.ErrProductNotOwned
		}
		if changed = len(ids); changed == 0 {
			return nil
		}
		if err := u.products.ChangeMany(ctx, ids, sellerID, change); err != nil {
			return err
		}
		if u.outbox == nil {
			return nil
		}
		for _, product := range news {
			if err := u.outbox.Enqueue(ctx, productPublishedEvent(product, product.Name)); err != nil {
				return err
			}
		}
		return nil
	})
	if err != nil {
		return 0, err
	}
	return changed, nil
}
