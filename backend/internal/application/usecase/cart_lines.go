package usecase

import (
	"slices"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func cartLine(cart *model.Cart, productID model.ID, variantID string) int {
	return slices.IndexFunc(cart.Items, func(item model.CartItem) bool {
		return item.ProductID == productID && item.VariantID == variantID
	})
}

func normalizeCartItems(items []model.CartItem) []model.CartItem {
	merged := make([]model.CartItem, 0, len(items))
	indexByLine := make(map[string]int, len(items))
	for _, item := range items {
		lineID := item.ProductID.Hex() + ":" + item.VariantID
		if index, ok := indexByLine[lineID]; ok {
			merged[index].Quantity += item.Quantity
			continue
		}
		indexByLine[lineID] = len(merged)
		merged = append(merged, item)
	}
	return merged
}

func cartItemFromProduct(
	product *model.Product,
	variantID string,
	quantity int,
) (model.CartItem, error) {
	return cartItemWithProductDetails(model.CartItem{
		ProductID: product.ID, VariantID: variantID, Quantity: quantity,
	}, product)
}

func cartItemWithProductDetails(item model.CartItem, product *model.Product) (model.CartItem, error) {
	priceSatang, variantSKU, variantName, err := cartItemPrice(product, item.VariantID)
	if err != nil {
		return model.CartItem{}, err
	}
	var flashSaleID model.ID
	var regularSatang int64
	if product.FlashSale != nil {
		flashSaleID = product.FlashSale.ID
		regularSatang, _, _, err = regularItemPrice(product, item.VariantID)
		if err != nil {
			return model.CartItem{}, err
		}
	}
	image := ""
	if len(product.Images) > 0 {
		image = product.Images[0]
	}
	for _, variant := range product.Variants {
		if variant.ID == item.VariantID && variant.Image != "" {
			image = variant.Image
		}
	}
	return model.CartItem{
		ProductID: product.ID, VariantID: item.VariantID,
		VariantSKU: variantSKU, VariantName: variantName,
		SellerID: product.SellerID, SellerName: product.SellerName,
		Name: product.Name, Price: satangToBaht(priceSatang), PriceSatang: priceSatang,
		Image: image, Quantity: item.Quantity,
		FlashSaleID: flashSaleID, RegularPriceSatang: regularSatang,
	}, nil
}

// cartItemPrice is what a line costs now: the regular price, or the flash
// sale price while the product (read through FlashSaleProducts) has one.
func cartItemPrice(product *model.Product, variantID string) (int64, string, string, error) {
	price, sku, name, err := regularItemPrice(product, variantID)
	if err != nil || product.FlashSale == nil {
		return price, sku, name, err
	}
	return model.FlashSalePrice(price, product.FlashSale.DiscountPercent), sku, name, nil
}

func regularItemPrice(product *model.Product, variantID string) (int64, string, string, error) {
	if len(product.Variants) == 0 {
		if variantID != "" {
			return 0, "", "", domain.ErrVariantNotFound
		}
		price, err := productPriceSatang(product)
		return price, "", "", err
	}
	if variantID == "" {
		return 0, "", "", domain.ErrVariantRequired
	}
	for _, variant := range product.Variants {
		if variant.ID != variantID {
			continue
		}
		if !variant.Active || variant.Stock <= 0 {
			return 0, "", "", domain.ErrVariantNotFound
		}
		price := variant.PriceSatang
		if price <= 0 {
			converted, err := bahtToSatang(variant.Price)
			if err != nil {
				return 0, "", "", err
			}
			price = converted
		}
		return price, variant.SKU, variant.Name, nil
	}
	return 0, "", "", domain.ErrVariantNotFound
}

func ensureRequestedStock(product *model.Product, variantID string, quantity int) error {
	if quantity < 1 {
		return domain.ErrInsufficientStock
	}
	if len(product.Variants) == 0 {
		if variantID != "" {
			return domain.ErrVariantNotFound
		}
		if product.Stock < quantity {
			return domain.ErrInsufficientStock
		}
		return nil
	}
	if variantID == "" {
		return domain.ErrVariantRequired
	}
	for _, variant := range product.Variants {
		if variant.ID == variantID && variant.Active {
			if variant.Stock < quantity {
				return domain.ErrInsufficientStock
			}
			return nil
		}
	}
	return domain.ErrVariantNotFound
}
