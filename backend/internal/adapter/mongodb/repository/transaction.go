package repository

import (
	"context"

	"ecommerce/backend/internal/domain"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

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

	_, err = session.WithTransaction(ctx, func(txCtx context.Context) (interface{}, error) {
		if err := fn(txCtx); err != nil {
			return nil, err
		}
		return nil, nil
	})
	return err
}
