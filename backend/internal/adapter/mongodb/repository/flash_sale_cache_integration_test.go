//go:build integration

package repository

import (
	"context"
	"fmt"
	"os"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/adapter/mongodb/db"
	"ecommerce/backend/internal/domain/model"
)

func TestCachedFlashSalesServesSnapshotAndDropsItOnWrites(t *testing.T) {
	uri := strings.TrimSpace(os.Getenv("MONGO_TEST_URI"))
	if uri == "" {
		t.Skip("MONGO_TEST_URI is not set; use scripts/test-integration.ps1")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	conn, err := db.Connect(uri, fmt.Sprintf("ecommerce_flash_cache_it_%d", time.Now().UnixNano()), 5, 1)
	if err != nil {
		t.Fatalf("connect: %v", err)
	}
	t.Cleanup(func() {
		_ = conn.Database.Drop(context.Background())
		_ = conn.Client.Disconnect(context.Background())
	})
	if err := db.RunMigrations(ctx, conn.Database); err != nil {
		t.Fatalf("migrate: %v", err)
	}
	cached := NewCachedFlashSales(NewFlashSaleRepository(conn.Database), time.Minute)
	now := time.Now().UTC()
	sellerID, running, later, other := model.NewID(), model.NewID(), model.NewID(), model.NewID()
	sale := &model.FlashSale{
		SellerID: sellerID, ProductID: running, DiscountPercent: 20, QuantityLimit: 5, RemainingUnits: 5,
		PerCustomerLimit: 2, StartsAt: now.Add(-time.Hour), EndsAt: now.Add(time.Hour),
	}
	if err := cached.Create(ctx, sale); err != nil {
		t.Fatalf("create: %v", err)
	}
	// Starts within the snapshot's lifetime: in it, but not active before its start.
	if err := cached.Create(ctx, &model.FlashSale{
		SellerID: sellerID, ProductID: later, DiscountPercent: 10, QuantityLimit: 5, RemainingUnits: 5,
		PerCustomerLimit: 1, StartsAt: now.Add(30 * time.Second), EndsAt: now.Add(time.Hour),
	}); err != nil {
		t.Fatalf("create later: %v", err)
	}

	ids := []model.ID{running, later, other}
	for i := 0; i < 5; i++ {
		active, err := cached.ActiveForProducts(ctx, ids, now)
		if err != nil {
			t.Fatalf("active: %v", err)
		}
		if len(active) != 1 || active[running].ID != sale.ID {
			t.Fatalf("want only the running sale, got %v", active)
		}
	}
	if cached.loads != 1 {
		t.Fatalf("five reads loaded the snapshot %d times", cached.loads)
	}
	active, err := cached.ActiveForProducts(ctx, ids, now.Add(31*time.Second))
	if err != nil || len(active) != 2 {
		t.Fatalf("the later sale must be active once it starts, without a reload: %v %v", active, err)
	}

	// Inside a transaction (checkout) the database answers, not the snapshot.
	tx := NewMongoTransactionManager(conn.Client)
	if err := tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		_, err := cached.ActiveForProducts(txCtx, ids, now)
		return err
	}); err != nil {
		t.Fatalf("transaction read: %v", err)
	}
	if cached.loads != 1 {
		t.Fatalf("a transactional read must not use or refill the snapshot (loads %d)", cached.loads)
	}

	if ok, err := cached.Cancel(ctx, sale.ID, sellerID, now); err != nil || !ok {
		t.Fatalf("cancel: %v %v", ok, err)
	}
	active, err = cached.ActiveForProducts(ctx, ids, now)
	if err != nil || len(active) != 0 || cached.loads != 2 {
		t.Fatalf("a cancel must drop the snapshot: active %v loads %d err %v", active, cached.loads, err)
	}

	uncached := NewCachedFlashSales(NewFlashSaleRepository(conn.Database), 0)
	if _, err := uncached.ActiveForProducts(ctx, ids, now); err != nil || uncached.loads != 0 {
		t.Fatalf("ttl 0 must query directly: loads %d err %v", uncached.loads, err)
	}
}
