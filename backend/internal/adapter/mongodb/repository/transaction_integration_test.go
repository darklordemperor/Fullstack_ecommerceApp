//go:build integration

package repository

import (
	"context"
	"errors"
	"os"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/adapter/mongodb/db"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// A caller that goes away must not cut off a statement: MongoDB could open
// the transaction after its abort and keep the locks for a minute.
func TestTransactionOutlivesItsCallerOnlyUntilTheStatementEnds(t *testing.T) {
	uri := strings.TrimSpace(os.Getenv("MONGO_TEST_URI"))
	if uri == "" {
		t.Skip("MONGO_TEST_URI is not set; use scripts/test-integration.ps1")
	}
	conn, err := db.Connect(uri, "ecommerce_tx_it_"+model.NewID().Hex(), 5, 1,
		db.WithClientTuning(db.ClientTuning{OperationTimeout: 30 * time.Second}))
	if err != nil {
		t.Fatalf("connect: %v", err)
	}
	t.Cleanup(func() {
		ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
		defer cancel()
		if err := conn.Database.Drop(ctx); err != nil {
			t.Errorf("a transaction kept its locks: %v", err)
		}
		_ = conn.Client.Disconnect(ctx)
	})
	items := conn.Database.Collection("items")
	manager := NewMongoTransactionManager(conn.Client)
	applied := false
	for name, run := range map[string]func(context.Context, func(context.Context) error) error{
		"majority": manager.WithinTransaction,
		"primary first": func(ctx context.Context, fn func(context.Context) error) error {
			return manager.WithinTransactionThen(ctx, fn, func() { applied = true })
		},
	} {
		t.Run(name, func(t *testing.T) {
			ctx, cancel := context.WithCancel(t.Context())
			defer cancel()
			calls := 0
			insert := func(txCtx context.Context) error {
				calls++
				cancel()
				_, err := items.InsertOne(txCtx, bson.M{"name": name})
				if err != nil {
					t.Errorf("the statement was cut off: %v", err)
				}
				return err
			}
			if err := run(ctx, insert); !errors.Is(err, context.Canceled) {
				t.Fatalf("error = %v, want cancelled", err)
			}
			if err := run(ctx, insert); !errors.Is(err, context.Canceled) || calls != 1 {
				t.Fatalf("a cancelled caller started a transaction: %v, %d calls", err, calls)
			}
			stored, err := items.CountDocuments(t.Context(), bson.M{})
			if err != nil || stored != 0 || applied {
				t.Fatalf("stored %d, applied %t, %v; want nothing", stored, applied, err)
			}
		})
	}
}
