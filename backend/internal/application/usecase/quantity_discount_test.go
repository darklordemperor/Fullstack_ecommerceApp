package usecase

import (
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestCartItemPriceWithQuantityDiscount(t *testing.T) {
	discount := &model.QuantityDiscount{MinQuantity: 3, DiscountPercent: 15}
	sale := &model.ProductFlashSale{ID: model.NewID(), DiscountPercent: 5}
	variants := []model.ProductVariant{{ID: "l", PriceSatang: 3333, Stock: 9, Active: true}}
	for name, test := range map[string]struct {
		product         model.Product
		variant         string
		quantity        int
		price, regular  int64
		quantityPercent int
	}{
		"too few units":   {model.Product{PriceSatang: 1000, QuantityDiscount: discount}, "", 2, 1000, 0, 0},
		"enough units":    {model.Product{PriceSatang: 1000, QuantityDiscount: discount}, "", 3, 850, 1000, 15},
		"rounded half up": {model.Product{PriceSatang: 1010, QuantityDiscount: discount}, "", 5, 859, 1010, 15},
		"variant price":   {model.Product{Variants: variants, QuantityDiscount: discount}, "l", 3, 2833, 3333, 15},
		"flash sale wins": {model.Product{PriceSatang: 1000, QuantityDiscount: discount, FlashSale: sale}, "", 3, 950, 1000, 0},
		"no discount":     {model.Product{PriceSatang: 1000}, "", 50, 1000, 0, 0},
	} {
		line, err := cartItemFromProduct(&test.product, test.variant, test.quantity)
		if err != nil {
			t.Fatalf("%s: %v", name, err)
		}
		if line.PriceSatang != test.price || line.RegularPriceSatang != test.regular ||
			line.QuantityDiscountPercent != test.quantityPercent {
			t.Errorf("%s: price %d, regular %d, percent %d", name,
				line.PriceSatang, line.RegularPriceSatang, line.QuantityDiscountPercent)
		}
	}
}
