package handler

import (
	"encoding/json"
	"net/http/httptest"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

func TestProductListsAnswerCardsOnRequest(t *testing.T) {
	products := []model.Product{{
		Name: "Lamp", Description: "Long text", PriceSatang: 12_500, Images: []string{"first.jpg", "second.jpg"},
		Variants:  []model.ProductVariant{{Name: "Small"}},
		FlashSale: &model.ProductFlashSale{DiscountPercent: 20},
	}, {Name: "No photo"}}
	read := func(query string) string {
		t.Helper()
		context, _ := gin.CreateTestContext(httptest.NewRecorder())
		context.Request = httptest.NewRequest("GET", "/products"+query, nil)
		encoded, err := json.Marshal(productPageView(context, &model.ProductPage{Items: products, CorrectedQuery: "lamp"}))
		if err != nil {
			t.Fatal(err)
		}
		return string(encoded)
	}

	card := read("?view=card")
	for _, want := range []string{`"price_satang":12500`, `"images":["first.jpg"]`, `"discount_percent":20`, `"corrected_query":"lamp"`, `"images":[]`} {
		if !strings.Contains(card, want) {
			t.Errorf("the card answer lacks %s: %s", want, card)
		}
	}
	for _, unwanted := range []string{"Long text", "second.jpg", "variants"} {
		if strings.Contains(card, unwanted) {
			t.Errorf("the card answer still has %q", unwanted)
		}
	}
	if full := read(""); !strings.Contains(full, "Long text") || !strings.Contains(full, "second.jpg") {
		t.Errorf("without view the answer must stay complete: %s", full)
	}
}
