//go:build integration

package repository

import (
	"context"
	"fmt"
	"os"
	"strings"
	"sync"
	"testing"
	"time"

	"ecommerce/backend/internal/adapter/mongodb/db"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/event"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// capturedCommand is a read command a repository sent, kept to be explained.
type capturedCommand struct {
	name       string
	collection string
	command    bson.Raw
}

// TestHotQueriesNeverCollectionScan runs the storefront, admin list and sales
// report reads through the real repositories, records the find, aggregate and
// count commands they send, and explains each one against the migrated
// database: none may plan a collection scan. Before migration v31 the
// catalog's newest-first page did (its index lacked the _id tiebreak), and
// with growing data that is the query that hurts first.
func TestHotQueriesNeverCollectionScan(t *testing.T) {
	uri := strings.TrimSpace(os.Getenv("MONGO_TEST_URI"))
	if uri == "" {
		t.Skip("MONGO_TEST_URI is not set; use scripts/test-integration.ps1")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 60*time.Second)
	defer cancel()

	var (
		mu        sync.Mutex
		recording bool
		commands  []capturedCommand
	)
	monitor := &event.CommandMonitor{Started: func(_ context.Context, started *event.CommandStartedEvent) {
		switch started.CommandName {
		case "find", "aggregate", "count", "findAndModify":
		default:
			return
		}
		mu.Lock()
		defer mu.Unlock()
		if !recording {
			return
		}
		collection, _ := started.Command.Lookup(started.CommandName).StringValueOK()
		commands = append(commands, capturedCommand{
			name: started.CommandName, collection: collection,
			command: append(bson.Raw(nil), started.Command...),
		})
	}}
	conn, err := db.Connect(uri, fmt.Sprintf("ecommerce_plans_it_%d", time.Now().UnixNano()), 5, 1,
		func(opts *options.ClientOptions) { opts.SetMonitor(monitor) })
	if err != nil {
		t.Fatalf("connect: %v", err)
	}
	t.Cleanup(func() {
		_ = conn.Database.Drop(context.Background())
		_ = conn.Client.Disconnect(context.Background())
	})
	database := conn.Database
	if err := db.RunMigrations(ctx, database); err != nil {
		t.Fatalf("migrate: %v", err)
	}
	sellerID, customerID := seedPlanFixtures(ctx, t, database)

	mu.Lock()
	recording = true
	mu.Unlock()

	products := NewProductRepository(database)
	orders := NewOrderRepository(database)
	ops := NewAdminOperationsRepository(database)
	sales := NewSalesReportRepository(database)
	picks := NewRecommendationRepository(database)
	parcels := NewParcelRepository(database)
	replies := NewReviewReplyRepository(database)
	suggestions := NewSearchSuggestionRepository(database)
	page := model.NewPageRequest(2, 20)
	window := model.SalesWindow{From: time.Now().AddDate(0, 0, -30), To: time.Now()}
	reads := map[string]func() error{
		"catalog newest": func() error {
			_, err := products.FindPage(ctx, model.ProductQuery{Page: 2, Limit: 20})
			return err
		},
		"catalog category": func() error {
			_, err := products.FindPage(ctx, model.ProductQuery{Category: "Fashion", Page: 1, Limit: 20})
			return err
		},
		"catalog price": func() error {
			_, err := products.FindPage(ctx, model.ProductQuery{Sort: "price_asc", Page: 1, Limit: 20})
			return err
		},
		"catalog bestseller": func() error {
			_, err := products.FindPage(ctx, model.ProductQuery{Sort: "rating", Page: 1, Limit: 20})
			return err
		},
		"search relevance": func() error {
			_, err := products.FindPage(ctx, model.ProductQuery{Search: "Lamp", Sort: "relevance", Page: 1, Limit: 20})
			return err
		},
		"search newest": func() error {
			_, err := products.FindPage(ctx, model.ProductQuery{Search: "Lamp", Page: 1, Limit: 20})
			return err
		},
		"storefront": func() error {
			_, err := products.FindPage(ctx, model.ProductQuery{SellerID: &sellerID, Page: 1, Limit: 20})
			return err
		},
		"admin products": func() error { _, _, err := products.PageAdmin(ctx, page, ""); return err },
		"seller products": func() error {
			_, _, err := products.PageBySeller(ctx, sellerID, page)
			return err
		},
		"admin orders": func() error { _, _, err := orders.Page(ctx, page, ""); return err },
		"admin order desk": func() error {
			_, err := ops.OrderPage(ctx, model.AdminOrderQuery{Page: 2, Limit: 20})
			return err
		},
		"customer orders": func() error {
			_, _, err := orders.PageByCustomer(ctx, customerID, model.OrderListQuery{
				Page: page, Search: "lamp", Statuses: []string{model.OrderStatusPaid},
			})
			return err
		},
		"seller orders": func() error {
			_, _, err := orders.PageBySeller(ctx, sellerID, model.OrderListQuery{Page: page})
			return err
		},
		"sales by day":  func() error { _, err := sales.OrderSalesByDay(ctx, window); return err },
		"top sellers":   func() error { _, err := sales.TopSellers(ctx, window, 10); return err },
		"top products":  func() error { _, err := sales.TopProducts(ctx, window, 10); return err },
		"cancellations": func() error { _, err := sales.CancelledOrdersByDay(ctx, window); return err },
		"refunds":       func() error { _, err := sales.CompletedRefundsByDay(ctx, window); return err },
		"commission":    func() error { _, err := sales.CommissionByDay(ctx, window); return err },
		"bought together": func() error {
			_, err := picks.BoughtTogether(ctx, []model.ID{model.NewID()}, 10)
			return err
		},
		"suggested products": func() error { _, err := suggestions.Products(ctx, "lam", 6); return err },
		"suggested shops":    func() error { _, err := suggestions.Shops(ctx, "lam", 3); return err },
		"seller reviews": func() error {
			_, _, err := replies.PageForSeller(ctx, sellerID, true, page)
			return err
		},
		"parcels to check": func() error {
			_, err := parcels.ClaimShippedParcel(ctx, []string{"Demo Express"}, time.Now())
			return err
		},
		"similar products": func() error {
			_, err := picks.InCategory(ctx, model.CategoryPicks{Category: "Fashion", MinSatang: 1, MaxSatang: 9_000_000, Limit: 10})
			return err
		},
	}
	for name, read := range reads {
		if err := read(); err != nil {
			t.Fatalf("%s: %v", name, err)
		}
	}
	mu.Lock()
	recording = false
	captured := commands
	mu.Unlock()
	if len(captured) < len(reads) {
		t.Fatalf("captured %d commands for %d reads", len(captured), len(reads))
	}

	for _, command := range captured {
		var explained bson.M
		if err := database.RunCommand(ctx, bson.D{
			{Key: "explain", Value: explainable(t, command.command)},
			{Key: "verbosity", Value: "queryPlanner"},
		}).Decode(&explained); err != nil {
			t.Fatalf("explain %s on %s: %v", command.name, command.collection, err)
		}
		if planHasCollectionScan(explained) {
			t.Errorf("%s on %s plans a COLLSCAN: %s", command.name, command.collection, command.command)
		}
	}
}

// explainable strips the session, cluster-time and database fields the
// driver adds to a command, which explain refuses inside its argument.
func explainable(t *testing.T, raw bson.Raw) bson.D {
	t.Helper()
	var command bson.D
	if err := bson.Unmarshal(raw, &command); err != nil {
		t.Fatalf("decode command: %v", err)
	}
	kept := bson.D{}
	for _, element := range command {
		if strings.HasPrefix(element.Key, "$") || element.Key == "lsid" || element.Key == "txnNumber" {
			continue
		}
		kept = append(kept, element)
	}
	return kept
}

// planHasCollectionScan walks an explain result (find, count or each
// aggregation stage) for a COLLSCAN stage, ignoring rejected plans.
func planHasCollectionScan(node any) bool {
	switch value := node.(type) {
	case bson.M:
		for key, child := range value {
			if key == "rejectedPlans" {
				continue
			}
			if key == "stage" && child == "COLLSCAN" {
				return true
			}
			if planHasCollectionScan(child) {
				return true
			}
		}
	case bson.D:
		for _, element := range value {
			if element.Key == "rejectedPlans" {
				continue
			}
			if element.Key == "stage" && element.Value == "COLLSCAN" {
				return true
			}
			if planHasCollectionScan(element.Value) {
				return true
			}
		}
	case bson.A:
		for _, child := range value {
			if planHasCollectionScan(child) {
				return true
			}
		}
	}
	return false
}

// seedPlanFixtures inserts enough products, orders, refunds and ledger
// entries that every read has something to plan against.
func seedPlanFixtures(ctx context.Context, t *testing.T, database *mongo.Database) (model.ID, model.ID) {
	t.Helper()
	sellerID, customerID := model.NewID(), model.NewID()
	now := time.Now().UTC()
	categories := []string{"Electronics", "Fashion", "Food"}
	var products, orders, refunds, ledger []any
	for i := 0; i < 60; i++ {
		created := now.Add(-time.Duration(i) * time.Hour)
		products = append(products, bson.M{
			"_id": model.NewID(), "seller_id": sellerID, "seller_name": "Plan Shop",
			"name": fmt.Sprintf("Lamp %d", i), "description": "Plan fixture.", "category": categories[i%3],
			"price": 100 + i, "price_satang": int64(10000 + i*100), "stock": 5, "sold_count": int64(i),
			"rating_average": float64(i%5) + 0.5, "rating_count": int64(i), "wishlist_count": int64(i),
			"unique_view_count": int64(i), "created_at": created, "updated_at": created,
		})
		orderID := model.NewID()
		order := bson.M{
			"_id": orderID, "customer_id": customerID, "customer_name": "Plan Customer",
			"seller_id": sellerID, "seller_name": "Plan Shop", "status": model.OrderStatusDelivered,
			"payment_status": model.PaymentStatusPaid, "total_satang": int64(10000),
			"items":      bson.A{bson.M{"product_id": model.NewID(), "name": "Lamp", "quantity": 1, "price_satang": int64(10000)}},
			"created_at": created, "updated_at": created,
		}
		switch i % 4 {
		case 0: // Paid before paid_at existed.
		case 1:
			order["status"], order["payment_status"] = model.OrderStatusCancelled, "failed"
			order["cancelled_at"] = created
		default:
			order["paid_at"] = created
		}
		orders = append(orders, order)
		refunds = append(refunds, bson.M{
			"_id": model.NewID(), "order_id": orderID, "status": model.RefundStatusCompleted,
			"amount_satang": int64(100), "completed_at": created, "created_at": created, "updated_at": created,
		})
		ledger = append(ledger, bson.M{
			"_id": model.NewID(), "seller_id": sellerID, "order_id": orderID, "kind": model.LedgerKindSale,
			"commission_satang": int64(10), "created_at": created,
		})
	}
	for collection, documents := range map[string][]any{
		"products": products, "orders": orders, "refund_requests": refunds, "seller_ledger": ledger,
	} {
		if _, err := database.Collection(collection).InsertMany(ctx, documents); err != nil {
			t.Fatalf("insert %s: %v", collection, err)
		}
	}
	return sellerID, customerID
}
