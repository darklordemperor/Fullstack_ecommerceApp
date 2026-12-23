package db

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"log/slog"
	"os"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

const (
	migrationLockID = "migrations"
	// migrationLockLease bounds how long a crashed holder blocks the others;
	// a working one keeps extending it.
	migrationLockLease = 2 * time.Minute
	migrationLockPoll  = 200 * time.Millisecond
)

// acquireMigrationLock takes the single migration lease, waiting while
// another instance holds an unexpired one, and returns its release. The
// upsert only matches a missing or expired lock; against a held one it tries
// to insert the same _id and gets a duplicate key error, meaning "wait".
func acquireMigrationLock(ctx context.Context, db *mongo.Database, lease time.Duration) (func(), error) {
	locks := db.Collection("schema_migration_lock")
	owner := migrationLockOwner()
	waited := false
	for {
		now := time.Now().UTC()
		_, err := locks.UpdateOne(ctx,
			bson.M{"_id": migrationLockID, "expires_at": bson.M{"$lt": now}},
			bson.M{"$set": bson.M{"owner": owner, "acquired_at": now, "expires_at": now.Add(lease)}},
			options.UpdateOne().SetUpsert(true),
		)
		if err == nil {
			if waited {
				slog.InfoContext(ctx, "migration lock acquired after waiting", "owner", owner)
			}
			stop := extendMigrationLock(locks, owner, lease)
			return func() {
				stop()
				releaseCtx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
				defer cancel()
				_, _ = locks.DeleteOne(releaseCtx, bson.M{"_id": migrationLockID, "owner": owner})
			}, nil
		}
		if !mongo.IsDuplicateKeyError(err) {
			return nil, err
		}
		if !waited {
			slog.InfoContext(ctx, "another instance is running migrations; waiting")
			waited = true
		}
		select {
		case <-ctx.Done():
			return nil, ctx.Err()
		case <-time.After(migrationLockPoll):
		}
	}
}

// extendMigrationLock keeps the lease of a running migration ahead of the
// clock, however long an index takes to build, until stop is called.
func extendMigrationLock(locks *mongo.Collection, owner string, lease time.Duration) (stop func()) {
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan struct{})
	go func() {
		defer close(done)
		ticker := time.NewTicker(lease / 4)
		defer ticker.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
				_, err := locks.UpdateOne(ctx,
					bson.M{"_id": migrationLockID, "owner": owner},
					bson.M{"$set": bson.M{"expires_at": time.Now().UTC().Add(lease)}},
				)
				if err != nil && ctx.Err() == nil {
					slog.Warn("migration lock not extended", "owner", owner, "error", err)
				}
			}
		}
	}()
	return func() {
		cancel()
		<-done
	}
}

func migrationLockOwner() string {
	host, _ := os.Hostname()
	suffix := make([]byte, 6)
	_, _ = rand.Read(suffix)
	return host + "-" + hex.EncodeToString(suffix)
}
