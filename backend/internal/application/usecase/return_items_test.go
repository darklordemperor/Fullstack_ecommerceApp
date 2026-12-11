package usecase

import (
	"errors"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestReturnItemsChoosesLinesAndUnits(t *testing.T) {
	lamp, shirt := model.NewID(), model.NewID()
	order := &model.Order{Items: []model.CartItem{
		{ProductID: lamp, Name: "Lamp", Quantity: 2, PriceSatang: 15000},
		{ProductID: shirt, VariantID: "m", VariantName: "M", Name: "Shirt", Quantity: 1, PriceSatang: 9000},
	}}
	pick := func(id model.ID, variant string, quantity int) model.ReturnItemRequest {
		return model.ReturnItemRequest{ProductID: id.Hex(), VariantID: variant, Quantity: quantity}
	}

	whole, partial, err := returnItems(order, nil)
	if err != nil || partial || len(whole) != 2 || whole[0].Quantity != 2 {
		t.Fatalf("no choice = %+v, partial %v, %v", whole, partial, err)
	}
	everything, partial, err := returnItems(order, []model.ReturnItemRequest{pick(shirt, "m", 1), pick(lamp, "", 2)})
	if err != nil || partial || len(everything) != 2 {
		t.Fatalf("every unit chosen is the whole order: %+v, partial %v, %v", everything, partial, err)
	}
	some, partial, err := returnItems(order, []model.ReturnItemRequest{pick(lamp, "", 1)})
	if err != nil || !partial || len(some) != 1 || some[0].Quantity != 1 || some[0].Name != "Lamp" {
		t.Fatalf("one lamp = %+v, partial %v, %v", some, partial, err)
	}
	if value := itemsValue(some); value != 15000 {
		t.Fatalf("one lamp is worth %d", value)
	}

	for name, choice := range map[string][]model.ReturnItemRequest{
		"too many units":            {pick(lamp, "", 3)},
		"no units":                  {pick(lamp, "", 0)},
		"not in the order":          {pick(model.NewID(), "", 1)},
		"wrong variant":             {pick(shirt, "l", 1)},
		"the same line twice":       {pick(lamp, "", 1), pick(lamp, "", 1)},
		"more lines than the order": {pick(lamp, "", 1), pick(shirt, "m", 1), pick(lamp, "", 1)},
	} {
		if _, _, err := returnItems(order, choice); !errors.Is(err, domain.ErrInvalidReturn) {
			t.Errorf("%s: %v, want ErrInvalidReturn", name, err)
		}
	}
}

func TestRestockLinesCoverOnlyReturnedUnits(t *testing.T) {
	seller, lamp, shirt := model.NewID(), model.NewID(), model.NewID()
	reservations := []model.StockReservation{
		{ID: model.NewID(), SellerID: seller, ProductID: lamp, Quantity: 2, Status: model.StockReservationCommitted},
		{ID: model.NewID(), SellerID: seller, ProductID: shirt, VariantID: "m", Quantity: 1, Status: model.StockReservationCommitted},
		{ID: model.NewID(), SellerID: model.NewID(), ProductID: lamp, Quantity: 5, Status: model.StockReservationCommitted},
		{ID: model.NewID(), SellerID: seller, ProductID: lamp, Quantity: 1, Status: model.StockReservationReleased},
	}
	whole := restockLines(&model.ReturnRequest{}, reservations, seller)
	if len(whole) != 2 {
		t.Fatalf("a whole return restocks the shop's committed lines: %+v", whole)
	}
	partial := restockLines(&model.ReturnRequest{Partial: true, Items: []model.ReturnItem{
		{ProductID: lamp, Quantity: 1},
	}}, reservations, seller)
	if len(partial) != 1 || partial[0].ProductID != lamp || partial[0].Quantity != 1 {
		t.Fatalf("one returned lamp restocks one lamp: %+v", partial)
	}
}
