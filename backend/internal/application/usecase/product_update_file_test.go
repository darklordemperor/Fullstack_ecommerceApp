package usecase

import (
	"context"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type updateFileShop struct {
	domain.ProductRepository
	products []model.Product
	updates  int
}

func (r *updateFileShop) FindBySeller(context.Context, model.ID) ([]model.Product, error) {
	return append([]model.Product{}, r.products...), nil
}

func (r *updateFileShop) Update(_ context.Context, id, _ model.ID, product model.Product) (bool, error) {
	r.updates++
	for i := range r.products {
		if r.products[i].ID == id {
			r.products[i] = product
			return true, nil
		}
	}
	return false, nil
}

type updateFileLock struct{ domain.ProductImportRepository }

func (updateFileLock) LockImports(context.Context, model.ID) error { return nil }

type updateFileOutbox struct {
	domain.NotificationOutboxRepository
	types []string
}

func (o *updateFileOutbox) Enqueue(_ context.Context, event *model.NotificationOutboxEvent) error {
	o.types = append(o.types, event.Type)
	return nil
}

func TestUpdateFileChangesOnlyWhatWasEdited(t *testing.T) {
	mug := model.Product{ID: model.NewID(), Name: "=Mug", Price: 100, PriceSatang: 10000, Stock: 5}
	lamp := model.Product{ID: model.NewID(), Name: "โคมไฟ", Price: 500, PriceSatang: 50000, Stock: 3}
	shirt := model.Product{ID: model.NewID(), Name: "Shirt", Price: 200, PriceSatang: 20000, Stock: 7, Variants: []model.ProductVariant{
		{ID: "m", Name: "M", Price: 200, PriceSatang: 20000, Stock: 3, Active: true},
		{ID: "l", Name: "L", Price: 220, PriceSatang: 22000, Stock: 4, Active: true},
	}}
	shop := &updateFileShop{products: []model.Product{mug, lamp, shirt}}
	outbox := &updateFileOutbox{}
	uc := NewProductUpdateFileUsecase(updateFileLock{}, shop, outbox, checkoutTx{})
	ctx, seller := context.Background(), model.NewID()

	exported, err := uc.Export(ctx, seller)
	if err != nil {
		t.Fatal(err)
	}
	file := string(exported)
	if !strings.Contains(file, "'=Mug,,100.00,5,5\n") {
		t.Fatalf("the name must not run as a formula:\n%s", file)
	}
	apply := func(text string, dryRun bool) *model.ProductUpdateResult {
		t.Helper()
		result, err := uc.Apply(ctx, seller, model.ProductImportRequest{CSV: text, DryRun: dryRun})
		if err != nil {
			t.Fatal(err)
		}
		return result
	}
	if result := apply(file, true); result.Rows != 4 || len(result.Changes) != 0 || len(result.Errors) != 0 {
		t.Fatalf("an unedited file = %+v", result)
	}

	// While the seller edits, one lamp and one mug are sold.
	shop.products[0].Stock, shop.products[1].Stock = 4, 2
	edited := strings.NewReplacer(
		"100.00,5,5", "80,5,5", // only the price: the sale stays counted
		"500.00,3,3", "500.00,10,3", // the stock was counted before the sale
		"200.00,3,3", "190.50,6,3",
	).Replace(file) + model.NewID().Hex() + ",,x,,10,1,1\n" + shirt.ID.Hex() + ",xl,x,,10,1,1\n" + "nonsense,,x,,free,-1,1\n"
	preview := apply(edited, true)
	if len(preview.Changes) != 2 || shop.updates != 0 || !preview.DryRun {
		t.Fatalf("preview = %+v, updates %d", preview, shop.updates)
	}
	codes := []string{}
	for _, refused := range preview.Errors {
		codes = append(codes, refused.Column+":"+refused.Code+":"+refused.Value)
	}
	if got := strings.Join(codes, " "); !strings.HasPrefix(got, "stock:stock_changed:2 product_id:unknown_product:") ||
		!strings.Contains(got, "variant_id:unknown_product:xl") || !strings.HasSuffix(got, "price:invalid_price:free stock:invalid_stock:-1") {
		t.Fatalf("refused cells = %s", got)
	}

	saved := apply(edited, false)
	if saved.Updated != 2 || shop.updates != 2 {
		t.Fatalf("saved = %+v, updates %d", saved, shop.updates)
	}
	if got := shop.products[0]; got.PriceSatang != 8000 || got.Price != 80 || got.Stock != 4 {
		t.Errorf("mug = %+v", got)
	}
	if got := shop.products[2]; got.PriceSatang != 19050 || got.Stock != 10 || got.Variants[0].Stock != 6 {
		t.Errorf("shirt = %+v", got)
	}
	if len(outbox.types) != 1 || outbox.types[0] != model.NotificationTypePriceDrop {
		t.Errorf("events = %v, want one price drop (the mug)", outbox.types)
	}
	if again := apply(edited, false); again.Updated != 0 || shop.updates != 2 {
		t.Errorf("the same file again changed %d", again.Updated)
	}
}
