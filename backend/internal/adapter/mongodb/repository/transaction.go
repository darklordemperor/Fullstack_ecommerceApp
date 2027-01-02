package repository

import (
	"context"
	"time"

	"ecommerce/backend/internal/domain"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
	"go.mongodb.org/mongo-driver/v2/mongo/writeconcern"
)

// storedTimeout bounds the wait for a commit to reach the disks of a majority.
const storedTimeout = 10 * time.Second

var _ domain.TransactionManager = (*MongoTransactionManager)(nil)

type MongoTransactionManager struct {
	client *mongo.Client
}

func NewMongoTransactionManager(client *mongo.Client) *MongoTransactionManager {
	return &MongoTransactionManager{client: client}
}

func (m *MongoTransactionManager) WithinTransaction(
	ctx context.Context,
	fn func(context.Context) error,
) error {
	session, err := m.client.StartSession()
	if err != nil {
		return err
	}
	defer session.EndSession(ctx)

	_, err = session.WithTransaction(context.WithoutCancel(ctx), untilCancelled(ctx, fn))
	return err
}

// untilCancelled runs fn and lets the transaction be aborted when the caller
// has gone, but never in the middle of a statement. Cutting off the first
// statement let the abort overtake it: MongoDB then opened the transaction
// after the abort, and it kept its locks until its lifetime of 60 seconds was
// over. The client's operation timeout still bounds every statement.
func untilCancelled(
	ctx context.Context,
	fn func(context.Context) error,
) func(context.Context) (interface{}, error) {
	return func(txCtx context.Context) (interface{}, error) {
		if err := ctx.Err(); err != nil {
			return nil, err
		}
		if err := fn(txCtx); err != nil {
			return nil, err
		}
		return nil, ctx.Err()
	}
}

// WithinTransactionThen commits on the primary first (about 2 ms), which ends
// the conflict with other transactions, and then waits for the journals of a
// majority (15 ms and more on a slow disk). A later transaction that builds on
// this one cannot be stored without it.
func (m *MongoTransactionManager) WithinTransactionThen(
	ctx context.Context,
	fn func(context.Context) error,
	applied func(),
) error {
	session, err := m.client.StartSession()
	if err != nil {
		return err
	}
	defer session.EndSession(ctx)

	_, err = session.WithTransaction(context.WithoutCancel(ctx), untilCancelled(ctx, fn),
		options.Transaction().SetWriteConcern(writeconcern.W1()))
	if err != nil {
		return err
	}
	applied()
	// Committing again changes nothing: the driver sends it with the majority
	// write concern, so it answers once the transaction is stored. Like the
	// first commit it does not stop when the customer hangs up.
	storedCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), storedTimeout)
	defer cancel()
	return session.CommitTransaction(storedCtx)
}
