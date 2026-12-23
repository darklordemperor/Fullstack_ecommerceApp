package usecase

import (
	"context"
	"slices"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type fakePicks struct {
	together []model.ID
	near     map[string][]model.ID
	any      map[string][]model.ID
}

func (f *fakePicks) BoughtTogether(context.Context, []model.ID, int) ([]model.ID, error) {
	return f.together, nil
}

type fakeCategory struct{ *fakePicks }

func (f fakeCategory) InCategory(_ context.Context, picks model.CategoryPicks) ([]model.ID, error) {
	if picks.MaxSatang > 0 {
		return f.near[picks.Category], nil
	}
	return f.any[picks.Category], nil
}

type fakeCatalog struct {
	domain.ProductRepository
	products map[model.ID]model.Product
}

func (f fakeCatalog) FindByID(_ context.Context, id model.ID) (*model.Product, error) {
	if product, ok := f.products[id]; ok {
		return &product, nil
	}
	return nil, nil
}

func (f fakeCatalog) FindByIDs(_ context.Context, ids []model.ID) ([]model.Product, error) {
	var found []model.Product
	for _, id := range ids {
		if product, ok := f.products[id]; ok {
			found = append(found, product)
		}
	}
	return found, nil
}

type fakeInterest struct {
	domain.EngagementRepository
	viewed, wished []model.ID
}

func (f fakeInterest) RecentProductIDs(context.Context, model.ID, int) ([]model.ID, error) {
	return f.viewed, nil
}

func (f fakeInterest) WishlistProductIDs(context.Context, model.ID, int) ([]model.ID, error) {
	return f.wished, nil
}

func catalogOf(products ...model.Product) fakeCatalog {
	catalog := fakeCatalog{products: map[model.ID]model.Product{}}
	for _, product := range products {
		catalog.products[product.ID] = product
	}
	return catalog
}

func idsOf(products []model.Product) []model.ID {
	ids := []model.ID{}
	for _, product := range products {
		ids = append(ids, product.ID)
	}
	return ids
}

func TestRelatedLeavesOutSoldOutProducts(t *testing.T) {
	catalog := catalogOf(
		model.Product{ID: "lamp", Category: "Home", PriceSatang: 1000, Stock: 1},
		model.Product{ID: "bulb", Stock: 5}, model.Product{ID: "gone", Stock: 0},
		model.Product{ID: "near", Stock: 1}, model.Product{ID: "dear", Stock: 1},
	)
	picks := &fakePicks{
		together: []model.ID{"gone", "bulb"},
		near:     map[string][]model.ID{"Home": {"near"}}, any: map[string][]model.ID{"Home": {"dear"}},
	}
	related, err := NewRecommendationUsecase(fakeCategory{picks}, catalog, nil).Related(t.Context(), "lamp")
	if err != nil {
		t.Fatal(err)
	}
	if got := idsOf(related.BoughtTogether); !slices.Equal(got, []model.ID{"bulb"}) {
		t.Errorf("bought together = %v", got)
	}
	if got := idsOf(related.Similar); !slices.Equal(got, []model.ID{"near", "dear"}) {
		t.Errorf("similar = %v, want about the same price first", got)
	}
}

func TestForUserMixesReasonsAndLeavesOutOwnProducts(t *testing.T) {
	catalog := catalogOf(
		model.Product{ID: "seen", Category: "Food", PriceSatang: 100, Stock: 1},
		model.Product{ID: "wish", Category: "Sports", PriceSatang: 900, Stock: 1},
		model.Product{ID: "with", Stock: 1}, model.Product{ID: "own", SellerID: "me", Stock: 1},
		model.Product{ID: "ball", Stock: 1}, model.Product{ID: "rice", Stock: 1},
	)
	picks := &fakePicks{
		together: []model.ID{"with", "own", "ball"},
		near:     map[string][]model.ID{"Sports": {"ball"}, "Food": {"rice"}},
	}
	interests := fakeInterest{viewed: []model.ID{"seen"}, wished: []model.ID{"wish"}}
	got, err := NewRecommendationUsecase(fakeCategory{picks}, catalog, interests).ForUser(t.Context(), "me")
	if err != nil {
		t.Fatal(err)
	}
	if ids := idsOf(got); !slices.Equal(ids, []model.ID{"with", "ball", "rice"}) {
		t.Fatalf("got %v", ids)
	}
	none, err := NewRecommendationUsecase(fakeCategory{picks}, catalog, fakeInterest{}).ForUser(t.Context(), "me")
	if err != nil || none == nil || len(none) != 0 {
		t.Fatalf("without history: %v, %v", none, err)
	}
}

func TestInterestsCountAWishTwice(t *testing.T) {
	got := interestsOf([]model.Product{
		{ID: "a", Category: "Food", PriceSatang: 100}, {ID: "b", Category: "Sports", PriceSatang: 100},
		{ID: "c", Category: "Sports", PriceSatang: 400},
	}, []model.ID{"c"})
	if len(got) != 2 || got[0].category != "Sports" || got[0].weight != 3 || got[0].priceSatang != 300 {
		t.Fatalf("got %+v", got)
	}
}
