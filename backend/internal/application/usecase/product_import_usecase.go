package usecase

import (
	"context"
	"fmt"
	"slices"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// ProductImportUsecase adds many products of a shop from a CSV file.
type ProductImportUsecase struct {
	categories domain.ProductCategoryRepository
	imports    domain.ProductImportRepository
	products   domain.ProductRepository
	users      domain.UserRepository
	outbox     domain.NotificationOutboxRepository
	tx         domain.TransactionManager
}

func NewProductImportUsecase(
	imports domain.ProductImportRepository,
	products domain.ProductRepository,
	users domain.UserRepository,
	outbox domain.NotificationOutboxRepository,
	tx domain.TransactionManager,
	categories domain.ProductCategoryRepository,
) *ProductImportUsecase {
	return &ProductImportUsecase{categories: categories, imports: imports, products: products, users: users, outbox: outbox, tx: tx}
}

// Import reads the file and, unless it is a dry run, adds every row without a
// refused cell: all of them or, on a failure, none. A name the shop already
// has is refused, so sending a file twice adds nothing twice. Followers get
// one notification for the file, not one per product.
func (u *ProductImportUsecase) Import(
	ctx context.Context,
	sellerID model.ID,
	req model.ProductImportRequest,
) (*model.ProductImportResult, error) {
	categories, err := u.categories.Get(ctx)
	if err != nil {
		return nil, err
	}
	read, err := readProductImport(req.CSV, categories.Items)
	if err != nil {
		return nil, err
	}
	if req.DryRun {
		result, err := u.withoutKnownNames(ctx, sellerID, *read)
		if err != nil {
			return nil, err
		}
		result.DryRun = true
		return result, nil
	}
	seller, err := u.users.FindByID(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	if seller == nil {
		return nil, domain.ErrNotFound
	}
	var result *model.ProductImportResult
	err = u.tx.WithinTransaction(ctx, func(ctx context.Context) error {
		// Two imports of one shop at the same time would not see each other's
		// names.
		if err := u.imports.LockImports(ctx, sellerID); err != nil {
			return err
		}
		var err error
		if result, err = u.withoutKnownNames(ctx, sellerID, *read); err != nil {
			return err
		}
		return u.add(ctx, sellerID, sellerDisplayName(seller), result)
	})
	if err != nil {
		return nil, err
	}
	return result, nil
}

func (u *ProductImportUsecase) add(
	ctx context.Context,
	sellerID model.ID,
	sellerName string,
	result *model.ProductImportResult,
) error {
	var first *model.Product
	for _, row := range result.Products {
		product := &model.Product{
			ID: model.NewID(), SellerID: sellerID, SellerName: sellerName,
			Name: row.Name, Description: row.Description, Category: row.Category,
			Price: satangToBaht(row.PriceSatang), PriceSatang: row.PriceSatang, Stock: row.Stock,
			Images: []string{}, Variants: []model.ProductVariant{},
		}
		if err := u.products.Create(ctx, product); err != nil {
			return err
		}
		if first == nil {
			first = product
		}
	}
	result.Created = len(result.Products)
	if first == nil {
		return nil
	}
	body := first.Name
	if more := result.Created - 1; more > 0 {
		body = fmt.Sprintf("%s and %d more", first.Name, more)
	}
	return u.outbox.Enqueue(ctx, productPublishedEvent(first, body))
}

// withoutKnownNames moves rows whose name the shop already uses to the
// refused ones. It returns a copy: a transaction may run it again.
func (u *ProductImportUsecase) withoutKnownNames(
	ctx context.Context,
	sellerID model.ID,
	read model.ProductImportResult,
) (*model.ProductImportResult, error) {
	names := make([]string, len(read.Products))
	for i, row := range read.Products {
		names[i] = row.Name
	}
	used, err := u.imports.NamesInShop(ctx, sellerID, names)
	if err != nil {
		return nil, err
	}
	result := read
	result.Products = []model.ProductImportRow{}
	result.Errors = slices.Clone(read.Errors)
	for _, row := range read.Products {
		if slices.Contains(used, row.Name) {
			result.Errors = append(result.Errors, importError(row.Row, "name", model.ImportCodeAlreadyInShop, row.Name))
			continue
		}
		result.Products = append(result.Products, row)
	}
	slices.SortStableFunc(result.Errors, func(a, b model.ProductImportError) int { return a.Row - b.Row })
	return &result, nil
}
