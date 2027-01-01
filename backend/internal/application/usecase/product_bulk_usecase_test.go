package usecase

import (
	"context"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type bulkProducts struct {
	*checkoutProductRepo
	changed []model.ID
}

func (b *bulkProducts) ChangeMany(_ context.Context, ids []model.ID, _ model.ID, _ model.ProductBulkChange) error {
	b.changed = ids
	return nil
}

func TestChangeManyAnnouncesOnlyNewProducts(t *testing.T) {
	seller, later := model.NewID(), time.Now().Add(time.Hour)
	product := func(change func(*model.Product)) *model.Product {
		p := &model.Product{ID: model.NewID(), SellerID: seller, Name: "Lamp", Hidden: true}
		change(p)
		return p
	}
	before := product(func(*model.Product) {})
	draft := product(func(p *model.Product) { p.Unannounced = true })
	planned := product(func(p *model.Product) { p.PublishAt = &later })
	onSale := product(func(p *model.Product) { p.Hidden = false })
	other := product(func(p *model.Product) { p.SellerID = model.NewID() })
	stored := map[model.ID]*model.Product{}
	for _, p := range []*model.Product{before, draft, planned, onSale, other} {
		stored[p.ID] = p
	}
	outbox := &notificationOutboxFake{}
	products := &bulkProducts{checkoutProductRepo: &checkoutProductRepo{products: stored}}
	shop := NewProductUsecase(products, nil).WithFollowerFanout(outbox, checkoutTx{})
	show := false
	change := model.ProductBulkChange{ProductIDs: []model.ID{before.ID, draft.ID, planned.ID, onSale.ID}, Hidden: &show}

	changed, err := shop.ChangeMany(t.Context(), seller, change)
	if err != nil || changed != 3 || len(products.changed) != 3 {
		t.Fatalf("changed %d, %v", changed, err)
	}
	if len(outbox.events) != 2 {
		t.Fatalf("%d announcements, want the draft and the planned one", len(outbox.events))
	}
	products.changed = nil
	change.ProductIDs = append(change.ProductIDs, other.ID)
	if _, err := shop.ChangeMany(t.Context(), seller, change); !errors.Is(err, domain.ErrProductNotOwned) || products.changed != nil {
		t.Fatalf("another shop's product: %v", err)
	}
	if _, err := shop.ChangeMany(t.Context(), seller, model.ProductBulkChange{
		ProductIDs: make([]model.ID, model.MaxBulkProducts+1), Hidden: &show,
	}); !errors.Is(err, domain.ErrInvalidProductBulkChange) {
		t.Fatalf("too many products: %v", err)
	}
}
