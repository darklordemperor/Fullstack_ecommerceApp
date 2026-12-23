//go:build integration

package db

import (
	"context"
	"fmt"
	"os"
	"strings"
	"sync"
	"testing"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"
)

// TestRunMigrationsFromConcurrentInstances starts migrations from several
// "replicas" on one fresh database at once: every one must succeed, each
// version recorded once. Without the lock the second recorder of a version
// failed with a duplicate key error and its process exited.
func TestRunMigrationsFromConcurrentInstances(t *testing.T) {
	uri := strings.TrimSpace(os.Getenv("MONGO_TEST_URI"))
	if uri == "" {
		t.Skip("MONGO_TEST_URI is not set; use scripts/test-integration.ps1")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 60*time.Second)
	defer cancel()
	name := fmt.Sprintf("ecommerce_migrate_lock_it_%d", time.Now().UnixNano())
	conns := make([]*Mongo, 3)
	for i := range conns {
		conn, err := Connect(uri, name, 5, 1)
		if err != nil {
			t.Fatalf("connect: %v", err)
		}
		conns[i] = conn
	}
	t.Cleanup(func() {
		_ = conns[0].Database.Drop(context.Background())
		for _, conn := range conns {
			_ = conn.Client.Disconnect(context.Background())
		}
	})
	var wg sync.WaitGroup
	errs := make([]error, len(conns))
	for i, conn := range conns {
		wg.Add(1)
		go func(i int, conn *Mongo) {
			defer wg.Done()
			errs[i] = RunMigrations(ctx, conn.Database)
		}(i, conn)
	}
	wg.Wait()
	for i, err := range errs {
		if err != nil {
			t.Fatalf("instance %d: %v", i, err)
		}
	}
	recorded, err := conns[0].Database.Collection("schema_migrations").CountDocuments(ctx, bson.M{})
	if err != nil || recorded != int64(len(migrations)) {
		t.Fatalf("recorded %d migrations (err %v), want %d", recorded, err, len(migrations))
	}
	if held, _ := conns[0].Database.Collection("schema_migration_lock").CountDocuments(ctx, bson.M{}); held != 0 {
		t.Fatalf("the lock must be released, %d left", held)
	}
}

// A migration longer than the lease keeps its lock, and others keep waiting.
func TestMigrationLockOutlivesItsLease(t *testing.T) {
	uri := strings.TrimSpace(os.Getenv("MONGO_TEST_URI"))
	if uri == "" {
		t.Skip("MONGO_TEST_URI is not set; use scripts/test-integration.ps1")
	}
	conn, err := Connect(uri, fmt.Sprintf("ecommerce_migrate_lease_it_%d", time.Now().UnixNano()), 5, 1)
	if err != nil {
		t.Fatalf("connect: %v", err)
	}
	t.Cleanup(func() {
		_ = conn.Database.Drop(context.Background())
		_ = conn.Client.Disconnect(context.Background())
	})
	const lease = 2 * time.Second
	release, err := acquireMigrationLock(context.Background(), conn.Database, lease)
	if err != nil {
		t.Fatalf("first lock: %v", err)
	}
	waiting, cancel := context.WithTimeout(context.Background(), 2*lease)
	defer cancel()
	if _, err := acquireMigrationLock(waiting, conn.Database, lease); err == nil {
		t.Fatal("a second instance took the lock of a running migration")
	}
	release()
	again, err := acquireMigrationLock(context.Background(), conn.Database, lease)
	if err != nil {
		t.Fatalf("lock after release: %v", err)
	}
	again()
}
