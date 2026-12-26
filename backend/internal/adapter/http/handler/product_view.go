package handler

import (
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// wantsCards says that the reader only shows a list: `view=card` leaves out
// what only the product or order page shows, most of the size.
// Without it the answer is what clients have always read.
func wantsCards(c *gin.Context) bool { return c.Query("view") == "card" }

// ordersView answers orders whole, or as the cards their reader may see.
func ordersView(c *gin.Context, orders []model.Order, cards func([]model.Order) []model.OrderCard) any {
	if !wantsCards(c) {
		return orders
	}
	return cards(orders)
}

func productsView(c *gin.Context, products []model.Product) any {
	if !wantsCards(c) {
		return products
	}
	return model.ProductCards(products)
}

func productPageView(c *gin.Context, page *model.ProductPage) any {
	if !wantsCards(c) {
		return page
	}
	return model.ProductCardPage{
		Items: model.ProductCards(page.Items), Meta: page.Meta, CorrectedQuery: page.CorrectedQuery,
	}
}

func relatedProductsView(c *gin.Context, related *model.RelatedProducts) any {
	if !wantsCards(c) {
		return related
	}
	return model.RelatedProductCards{
		BoughtTogether: model.ProductCards(related.BoughtTogether),
		Similar:        model.ProductCards(related.Similar),
	}
}
