package usecase

import (
	"context"
	"errors"
	"fmt"
	"maps"
	"slices"
	"strconv"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// ProductUsecase holds storefront listing and seller product-CRUD rules.
type ProductUsecase struct {
	products domain.ProductRepository
	// stored also has the products their seller hid.
	stored domain.ProductRepository
	users  domain.UserRepository
	outbox domain.NotificationOutboxRepository
	tx     domain.TransactionManager

	categories domain.ProductCategoryRepository
}

func (u *ProductUsecase) WithFollowerFanout(
	outbox domain.NotificationOutboxRepository,
	tx domain.TransactionManager,
) *ProductUsecase {
	u.outbox = outbox
	u.tx = tx
	return u
}

func NewProductUsecase(products domain.ProductRepository, users domain.UserRepository) *ProductUsecase {
	return &ProductUsecase{products: products, stored: products, users: users}
}

// WithStoredProducts gives sellers access to the products they hid, which the
// storefront's repository leaves out.
func (u *ProductUsecase) WithStoredProducts(stored domain.ProductRepository) *ProductUsecase {
	u.stored = stored
	return u
}

// Own returns a product of the seller, hidden or not.
func (u *ProductUsecase) Own(ctx context.Context, id, sellerID model.ID) (*model.Product, error) {
	product, err := u.products.FindByID(ctx, id)
	if err == nil && product == nil {
		product, err = u.stored.FindByID(ctx, id)
	}
	if err != nil {
		return nil, err
	}
	if product == nil || product.SellerID != sellerID {
		return nil, domain.ErrProductNotOwned
	}
	return product, nil
}

// SetQuantityDiscount changes the product's quantity discount; nil removes it.
// Carts show the new price when they are next read, and a checkout uses the
// price of its moment.
func (u *ProductUsecase) SetQuantityDiscount(
	ctx context.Context, id, sellerID model.ID, discount *model.QuantityDiscount,
) (*model.Product, error) {
	if discount != nil && !discount.Valid() {
		return nil, domain.ErrInvalidQuantityDiscount
	}
	found, err := u.products.SetQuantityDiscount(ctx, id, sellerID, discount)
	if err != nil {
		return nil, err
	}
	if !found {
		return nil, domain.ErrProductNotOwned
	}
	return u.Own(ctx, id, sellerID)
}

// Hide takes a product off the shop, until publishAt if that is set. Orders
// already placed for it go on as usual.
func (u *ProductUsecase) Hide(
	ctx context.Context, id, sellerID model.ID, publishAt *time.Time,
) (*model.Product, error) {
	if err := checkPublishTime(publishAt, time.Now()); err != nil {
		return nil, err
	}
	found, err := u.products.SetHidden(ctx, id, sellerID, true, publishAt)
	if err != nil {
		return nil, err
	}
	if !found {
		return nil, domain.ErrProductNotOwned
	}
	return u.Own(ctx, id, sellerID)
}

// Show puts a hidden product on the shop. The shop's followers hear about one
// that was never on sale, or that goes on sale before its planned time.
func (u *ProductUsecase) Show(ctx context.Context, id, sellerID model.ID) (*model.Product, error) {
	product, err := u.Own(ctx, id, sellerID)
	if err != nil {
		return nil, err
	}
	err = u.inTransaction(ctx, func(ctx context.Context) error {
		found, err := u.products.SetHidden(ctx, id, sellerID, false, nil)
		if err != nil {
			return err
		}
		if !found {
			return domain.ErrProductNotOwned
		}
		news := product.Unannounced || product.PublishAt != nil
		if !news || u.outbox == nil {
			return nil
		}
		return u.outbox.Enqueue(ctx, productPublishedEvent(product, product.Name))
	})
	if err != nil {
		return nil, err
	}
	return u.Own(ctx, id, sellerID)
}

// Copy starts a new product from one of the seller's own. The copy is hidden
// until the seller shows it and has no stock: the units belong to the original,
// and so do its reviews, questions and sales.
func (u *ProductUsecase) Copy(
	ctx context.Context, id, sellerID model.ID, name string,
) (*model.Product, error) {
	source, err := u.Own(ctx, id, sellerID)
	if err != nil {
		return nil, err
	}
	name = strings.TrimSpace(name)
	if name == "" {
		name = source.Name + " (copy)"
	}
	product := &model.Product{
		ID:               model.NewID(),
		SellerID:         source.SellerID,
		SellerName:       source.SellerName,
		Name:             name,
		Description:      source.Description,
		Price:            source.Price,
		PriceSatang:      source.PriceSatang,
		Category:         source.Category,
		Images:           slices.DeleteFunc(slices.Clone(source.Images), model.IsInlineImage),
		Variants:         slices.Clone(source.Variants),
		QuantityDiscount: source.QuantityDiscount,
		Specifications:   source.Specifications,
		SizeTable:        source.SizeTable,
		Hidden:           true,
		Unannounced:      true,
	}
	for i := range product.Variants {
		variant := &product.Variants[i]
		variant.ID, variant.Stock = model.NewID().Hex(), 0
		variant.Options = maps.Clone(variant.Options)
	}
	if err := u.products.Create(ctx, product); err != nil {
		return nil, err
	}
	return product, nil
}

func (u *ProductUsecase) inTransaction(ctx context.Context, write func(context.Context) error) error {
	if u.tx == nil {
		return write(ctx)
	}
	return u.tx.WithinTransaction(ctx, write)
}

// List returns a filtered storefront page with stable pagination metadata.
func (u *ProductUsecase) List(ctx context.Context, query model.ProductQuery) (*model.ProductPage, error) {
	query.Category = strings.TrimSpace(query.Category)
	query.Search = strings.TrimSpace(query.Search)
	query.Sort = strings.TrimSpace(query.Sort)
	return u.products.FindPage(ctx, query)
}

// Get returns a single product or domain.ErrNotFound.
func (u *ProductUsecase) Get(ctx context.Context, id model.ID) (*model.Product, error) {
	product, err := u.products.FindByID(ctx, id)
	if err != nil {
		return nil, err
	}
	if product == nil {
		return nil, domain.ErrNotFound
	}
	seller, err := u.users.FindByID(ctx, product.SellerID)
	if err != nil {
		return nil, err
	}
	if seller == nil || seller.Banned || seller.SellerStatus != "approved" {
		return nil, domain.ErrNotFound
	}
	return product, nil
}

// Create publishes a new product for the seller, stamping the shop/display name
// from the seller's profile.
func (u *ProductUsecase) Create(ctx context.Context, sellerID model.ID, req model.ProductRequest) (*model.Product, error) {
	if err := checkPublishTime(req.PublishAt, time.Now()); err != nil {
		return nil, err
	}
	user, err := u.users.FindByID(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	if user == nil {
		return nil, domain.ErrNotFound
	}
	canonical, err := canonicalProductFromRequest(req)
	if err != nil {
		return nil, err
	}
	if err := checkProductImages(canonical.Images, nil); err != nil {
		return nil, err
	}

	sellerName := sellerDisplayName(user)
	product := &model.Product{
		ID:             model.NewID(),
		SellerID:       sellerID,
		SellerName:     sellerName,
		Name:           canonical.Name,
		Description:    canonical.Description,
		Price:          canonical.Price,
		PriceSatang:    canonical.PriceSatang,
		Stock:          canonical.Stock,
		Category:       canonical.Category,
		Images:         canonical.Images,
		Variants:       canonical.Variants,
		Specifications: canonical.Specifications,
		SizeTable:      canonical.SizeTable,
		Hidden:         req.PublishAt != nil,
		PublishAt:      req.PublishAt,
		Unannounced:    req.PublishAt != nil,
	}
	create := func(writeCtx context.Context) error {
		if err := u.products.Create(writeCtx, product); err != nil {
			return err
		}
		// Followers hear about a scheduled product when it goes on sale.
		if u.outbox == nil || product.Hidden {
			return nil
		}
		return u.outbox.Enqueue(writeCtx, productPublishedEvent(product, product.Name))
	}
	if err := u.inTransaction(ctx, create); err != nil {
		return nil, err
	}
	return product, nil
}

// sellerDisplayName is the shop's name, or the seller's own without one.
func sellerDisplayName(seller *model.User) string {
	if seller.ShopName != "" {
		return seller.ShopName
	}
	return seller.Name + " " + seller.Lastname
}

// productPublishedEvent tells the shop's followers about a new product.
func productPublishedEvent(product *model.Product, body string) *model.NotificationOutboxEvent {
	return &model.NotificationOutboxEvent{
		EventKey: "product:" + product.ID.Hex() + ":published",
		SellerID: product.SellerID,
		Type:     model.NotificationTypeProduct,
		Title:    "New product from " + product.SellerName,
		Body:     body,
		Data: map[string]string{
			"seller_id":  product.SellerID.Hex(),
			"product_id": product.ID.Hex(),
		},
	}
}

// Update edits a product the seller owns, returning the fresh record or
// domain.ErrProductNotOwned when it does not exist or belongs to someone else.
func (u *ProductUsecase) Update(ctx context.Context, id, sellerID model.ID, req model.ProductRequest) (*model.Product, error) {
	canonical, err := canonicalProductFromRequest(req)
	if err != nil {
		return nil, err
	}
	// Inline images the product already has may be resent until the backfill
	// moves them; new ones must be uploaded.
	kept := map[string]bool{}
	current, err := u.stored.FindByID(ctx, id)
	if err != nil {
		return nil, err
	}
	if current != nil && current.SellerID == sellerID {
		for _, image := range current.Images {
			kept[image] = true
		}
		keepVariantImages(canonical, req, current)
		if req.Specifications == nil {
			canonical.Specifications = current.Specifications
		}
		if req.SizeTable == nil {
			canonical.SizeTable = current.SizeTable
		}
	}
	if err := checkProductImages(canonical.Images, kept); err != nil {
		return nil, err
	}
	update := func(writeCtx context.Context) error {
		updated, err := u.products.Update(writeCtx, id, sellerID, canonical)
		if err != nil {
			return err
		}
		if !updated {
			return domain.ErrProductNotOwned
		}
		return enqueuePriceDrop(writeCtx, u.outbox, current, canonical)
	}
	if err := u.inTransaction(ctx, update); err != nil {
		return nil, err
	}
	return u.Own(ctx, id, sellerID)
}

// keepVariantImages carries over the photos of variants whose request does not
// mention one, as older apps send it, while the product still has the photo.
func keepVariantImages(edited model.Product, req model.ProductRequest, current *model.Product) {
	for i, draft := range req.Variants {
		variant := &edited.Variants[i]
		if draft.Image != nil {
			continue
		}
		for _, before := range current.Variants {
			if before.ID == variant.ID && slices.Contains(edited.Images, before.Image) {
				variant.Image = before.Image
			}
		}
	}
}

// enqueuePriceDrop tells the product's wishlisters when the seller cut the
// regular price by at least model.PriceDropMinPercent. Each cut is its own
// event; customers get at most one alert per product and day (the
// notification dedupe key carries the date).
func enqueuePriceDrop(
	ctx context.Context,
	outbox domain.NotificationOutboxRepository,
	before *model.Product,
	after model.Product,
) error {
	if outbox == nil || before == nil || !model.IsPriceDrop(before.PriceSatang, after.PriceSatang) {
		return nil
	}
	now := time.Now().UTC()
	return outbox.Enqueue(ctx, &model.NotificationOutboxEvent{
		EventKey: "price_drop:" + before.ID.Hex() + ":" + strconv.FormatInt(now.UnixNano(), 10),
		SellerID: before.SellerID,
		Type:     model.NotificationTypePriceDrop,
		Title:    "Price drop on your wishlist",
		Body: fmt.Sprintf("%s is now %s (was %s).", after.Name,
			model.FormatBaht(after.PriceSatang), model.FormatBaht(before.PriceSatang)),
		Data: map[string]string{
			"product_id":   before.ID.Hex(),
			"price_satang": strconv.FormatInt(after.PriceSatang, 10),
			"drop_date":    now.Format(time.DateOnly),
		},
	})
}

func canonicalProductFromRequest(req model.ProductRequest) (model.Product, error) {
	product, err := canonicalOffer(req)
	if err != nil {
		return product, err
	}
	valid := true
	if req.Specifications != nil {
		product.Specifications, valid = model.CleanSpecifications(*req.Specifications)
	}
	if valid && req.SizeTable != nil {
		product.SizeTable, valid = req.SizeTable.Clean()
	}
	if !valid {
		return model.Product{}, domain.ErrInvalidProductDetails
	}
	return product, nil
}

// canonicalOffer checks what is sold: texts, photos, prices and stock.
func canonicalOffer(req model.ProductRequest) (model.Product, error) {
	name := strings.TrimSpace(req.Name)
	description := strings.TrimSpace(req.Description)
	category := strings.TrimSpace(req.Category)
	if name == "" || description == "" || category == "" || len(req.Images) > 8 || len(req.Variants) > 50 {
		return model.Product{}, domain.ErrInvalidProduct
	}
	images := make([]string, 0, len(req.Images))
	for _, image := range req.Images {
		image = strings.TrimSpace(image)
		if image == "" || len(image) > 2_000_000 {
			return model.Product{}, domain.ErrInvalidProduct
		}
		images = append(images, image)
	}
	if len(req.Variants) == 0 {
		priceSatang, err := bahtToSatang(req.Price)
		if err != nil ||
			priceSatang < model.ProductMinPriceSatang ||
			priceSatang > model.ProductMaxPriceSatang ||
			req.Stock < 0 || req.Stock > 1_000_000 {
			return model.Product{}, domain.ErrInvalidProduct
		}
		return model.Product{
			Name: name, Description: description, Category: category,
			Price: req.Price, PriceSatang: priceSatang, Stock: req.Stock,
			Images: images, Variants: []model.ProductVariant{},
		}, nil
	}

	variants := make([]model.ProductVariant, 0, len(req.Variants))
	ids := make(map[string]bool, len(req.Variants))
	skus := make(map[string]bool, len(req.Variants))
	var stock int
	var minimumPrice int64
	for _, draft := range req.Variants {
		id := strings.TrimSpace(draft.ID)
		if id == "" {
			id = model.NewID().Hex()
		}
		sku := strings.ToUpper(strings.TrimSpace(draft.SKU))
		variantName := strings.TrimSpace(draft.Name)
		priceSatang, err := bahtToSatang(draft.Price)
		if err != nil ||
			priceSatang < model.ProductMinPriceSatang ||
			priceSatang > model.ProductMaxPriceSatang ||
			len(id) > 64 || sku == "" || len(sku) > 64 ||
			variantName == "" || len(variantName) > 120 ||
			draft.Stock < 0 || draft.Stock > 1_000_000 || ids[id] || skus[sku] {
			return model.Product{}, domain.ErrInvalidProduct
		}
		active := true
		if draft.Active != nil {
			active = *draft.Active
		}
		options := make(map[string]string, len(draft.Options))
		for key, value := range draft.Options {
			key = strings.TrimSpace(key)
			value = strings.TrimSpace(value)
			if key == "" || value == "" || len(key) > 40 || len(value) > 80 {
				return model.Product{}, domain.ErrInvalidProduct
			}
			options[key] = value
		}
		image := ""
		if draft.Image != nil {
			image = strings.TrimSpace(*draft.Image)
		}
		if image != "" && (model.IsInlineImage(image) || !slices.Contains(images, image)) {
			return model.Product{}, domain.ErrInvalidProduct
		}
		ids[id] = true
		skus[sku] = true
		if active {
			stock += draft.Stock
			if minimumPrice == 0 || priceSatang < minimumPrice {
				minimumPrice = priceSatang
			}
		}
		variants = append(variants, model.ProductVariant{
			ID: id, SKU: sku, Name: variantName, Options: options,
			Price: draft.Price, PriceSatang: priceSatang, Stock: draft.Stock, Active: active, Image: image,
		})
	}
	if minimumPrice == 0 {
		return model.Product{}, domain.ErrInvalidProduct
	}
	return model.Product{
		Name: name, Description: description, Category: category,
		Price: satangToBaht(minimumPrice), PriceSatang: minimumPrice,
		Stock: stock, Images: images, Variants: variants,
	}, nil
}

// Delete removes a product the seller owns.
func (u *ProductUsecase) Delete(ctx context.Context, id, sellerID model.ID) error {
	deleted, err := u.products.Delete(ctx, id, sellerID)
	if err != nil {
		return err
	}
	if !deleted {
		return domain.ErrProductNotOwned
	}
	return nil
}

func checkProductImages(images []string, kept map[string]bool) error {
	for _, image := range images {
		if err := checkImageReference(image, kept); err != nil {
			if errors.Is(err, domain.ErrInvalidImage) {
				return domain.ErrInvalidProduct
			}
			return err
		}
	}
	return nil
}
