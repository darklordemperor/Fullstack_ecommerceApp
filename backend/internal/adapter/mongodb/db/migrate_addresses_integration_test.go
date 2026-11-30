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

func TestMigrateLegacyAddressBookBackfillsOnce(t *testing.T) {
	uri := strings.TrimSpace(os.Getenv("MONGO_TEST_URI"))
	if uri == "" {
		t.Skip("MONGO_TEST_URI is not set; use scripts/test-integration.ps1")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	mongoDB, err := Connect(uri, fmt.Sprintf("ecommerce_addr_it_%d", time.Now().UnixNano()), 5, 1)
	if err != nil {
		t.Fatalf("connect: %v", err)
	}
	t.Cleanup(func() {
		_ = mongoDB.Database.Drop(context.Background())
		_ = mongoDB.Client.Disconnect(context.Background())
	})
	users := mongoDB.Database.Collection("users")
	now := time.Now().UTC()
	legacyID, bookID, emptyID := model.NewID(), model.NewID(), model.NewID()
	existing := model.Address{ID: model.NewID(), RecipientName: "Kept", Line1: "Kept", IsDefault: true}
	if _, err := users.InsertMany(ctx, []any{
		bson.M{"_id": legacyID, "name": "Ada", "lastname": "Lovelace", "email": "a@example.com",
			"role": bson.A{"customer"}, "address": " 99/1 Sukhumvit ", "created_at": now, "updated_at": now},
		bson.M{"_id": bookID, "name": "Bob", "email": "b@example.com", "role": bson.A{"customer"},
			"address": "Ignored", "addresses": []model.Address{existing}, "created_at": now, "updated_at": now},
		bson.M{"_id": emptyID, "name": "Cy", "email": "c@example.com", "role": bson.A{"customer"},
			"address": "", "created_at": now, "updated_at": now},
	}); err != nil {
		t.Fatalf("insert fixtures: %v", err)
	}

	for run := 0; run < 2; run++ {
		if err := migrateLegacyAddressBook(ctx, mongoDB.Database); err != nil {
			t.Fatalf("migration run %d: %v", run+1, err)
		}
	}

	read := func(id model.ID) model.User {
		t.Helper()
		var user model.User
		if err := users.FindOne(ctx, bson.M{"_id": id}).Decode(&user); err != nil {
			t.Fatalf("read %s: %v", id, err)
		}
		return user
	}
	migrated := read(legacyID)
	if len(migrated.Addresses) != 1 {
		t.Fatalf("legacy user should get exactly one entry after two runs: %+v", migrated.Addresses)
	}
	entry := migrated.Addresses[0]
	if entry.Line1 != "99/1 Sukhumvit" || entry.RecipientName != "Ada Lovelace" ||
		!entry.IsDefault || !entry.NeedsReview || migrated.Address != " 99/1 Sukhumvit " {
		t.Fatalf("unexpected migrated entry: %+v (mirror %q)", entry, migrated.Address)
	}
	if kept := read(bookID); len(kept.Addresses) != 1 || kept.Addresses[0].ID != existing.ID {
		t.Fatalf("an existing book must not be touched: %+v", kept.Addresses)
	}
	if empty := read(emptyID); len(empty.Addresses) != 0 {
		t.Fatalf("users without an address get no entry: %+v", empty.Addresses)
	}
}
