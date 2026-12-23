//go:build integration

package app_test

import (
	"net/http"
	"sync"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// TestProductImport checks a file, adds it from two devices at once, and
// finds each product once with one notification for the file.
func TestProductImport(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	send := func(token, csv string, dryRun bool) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/seller/products/import", token, "",
			map[string]any{"csv": csv, "dry_run": dryRun})
	}
	decode := func(response apiResponse) model.ProductImportResult {
		t.Helper()
		var out model.ProductImportResult
		decodeJSON(t, response.Data, &out)
		return out
	}
	const file = "name,description,category,price,stock\n" +
		"Import cup,Blue,Food,120,4\nImport bad,No price,Food,free,1\nImport lamp,Warm,Electronics,\"1,250.50\",2\n"

	requireError(t, send(customer.Token, file, true), http.StatusForbidden, "forbidden")
	requireError(t, send(seller.Token, "name,price\nA,1\n", true), http.StatusBadRequest, "import_columns")

	checked := send(seller.Token, file, true)
	requireSuccess(t, checked, http.StatusOK)
	if got := decode(checked); !got.DryRun || got.Created != 0 || len(got.Products) != 2 ||
		len(got.Errors) != 1 || got.Errors[0] != (model.ProductImportError{Row: 3, Column: "price", Code: "invalid_price", Value: "free"}) {
		t.Fatalf("checked = %+v", got)
	}
	ctx := t.Context()
	products := server.database.Collection("products")
	mine := bson.M{"name": bson.M{"$regex": "^Import "}}
	if n, err := products.CountDocuments(ctx, mine); err != nil || n != 0 {
		t.Fatalf("a check stored %d products (%v)", n, err)
	}

	var both sync.WaitGroup
	results := make([]model.ProductImportResult, 2)
	for i := range results {
		both.Go(func() { results[i] = decode(send(seller.Token, file, false)) })
	}
	both.Wait()
	if results[0].Created+results[1].Created != 2 {
		t.Fatalf("created %d and %d, want 2 together", results[0].Created, results[1].Created)
	}
	if n, err := products.CountDocuments(ctx, mine); err != nil || n != 2 {
		t.Fatalf("stored %d products (%v), want 2", n, err)
	}
	var lamp struct {
		PriceSatang int64     `bson:"price_satang"`
		SellerName  string    `bson:"seller_name"`
		CreatedAt   time.Time `bson:"created_at"`
	}
	if err := products.FindOne(ctx, bson.M{"name": "Import lamp"}).Decode(&lamp); err != nil {
		t.Fatal(err)
	}
	if lamp.PriceSatang != 125_050 || lamp.SellerName == "" || lamp.CreatedAt.IsZero() {
		t.Fatalf("lamp = %+v", lamp)
	}
	events, err := server.database.Collection("notification_outbox").CountDocuments(ctx, bson.M{"body": "Import cup and 1 more"})
	if err != nil || events != 1 {
		t.Fatalf("%d notifications (%v), want one for the file", events, err)
	}
	again := decode(send(seller.Token, file, false))
	if again.Created != 0 || len(again.Errors) != 3 || again.Errors[0].Code != model.ImportCodeAlreadyInShop {
		t.Fatalf("the same file again = %+v", again)
	}
}
