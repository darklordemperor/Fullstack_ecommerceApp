//go:build integration

package db

import (
	"context"
	"fmt"
	"os"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestMigrateDeletedAccountSupportKeepsOtherRequests(t *testing.T) {
	uri := strings.TrimSpace(os.Getenv("MONGO_TEST_URI"))
	if uri == "" {
		t.Skip("MONGO_TEST_URI is not set; use scripts/test-integration.ps1")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	mongoDB, err := Connect(uri, fmt.Sprintf("ecommerce_support_it_%d", time.Now().UnixNano()), 5, 1)
	if err != nil {
		t.Fatalf("connect: %v", err)
	}
	t.Cleanup(func() {
		_ = mongoDB.Database.Drop(context.Background())
		_ = mongoDB.Client.Disconnect(context.Background())
	})
	deleted, active, unknown := model.NewID(), model.NewID(), model.NewID()
	if _, err := mongoDB.Database.Collection("users").InsertMany(ctx, []any{
		bson.M{"_id": deleted, "email": "deleted@deleted.invalid", "deleted_at": time.Now().UTC()},
		bson.M{"_id": active, "email": "a@example.com"},
	}); err != nil {
		t.Fatalf("insert users: %v", err)
	}
	tickets := mongoDB.Database.Collection("support_tickets")
	if _, err := tickets.InsertMany(ctx, []any{
		bson.M{"_id": model.NewID(), "customer_id": deleted, "subject": "one"},
		bson.M{"_id": model.NewID(), "customer_id": deleted, "subject": "two"},
		bson.M{"_id": model.NewID(), "customer_id": active, "subject": "kept"},
		bson.M{"_id": model.NewID(), "customer_id": unknown, "subject": "no account found, kept"},
	}); err != nil {
		t.Fatalf("insert tickets: %v", err)
	}

	for run := 1; run <= 2; run++ {
		if err := migrateDeletedAccountSupport(ctx, mongoDB.Database); err != nil {
			t.Fatalf("migration run %d: %v", run, err)
		}
		gone, err := tickets.CountDocuments(ctx, bson.M{"customer_id": deleted})
		if err != nil {
			t.Fatal(err)
		}
		kept, err := tickets.CountDocuments(ctx, bson.M{})
		if err != nil {
			t.Fatal(err)
		}
		if gone != 0 || kept != 2 {
			t.Fatalf("run %d: %d requests of the deleted account left, %d in total; want 0 and 2", run, gone, kept)
		}
	}
}
