package db

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"sort"
	"strings"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// Migration is a single ordered, idempotent schema change. For MongoDB
// (schemaless) these are chiefly index definitions and data backfills. Every
// applied version is recorded in the schema_migrations collection so a
// migration runs exactly once across all nodes and deploys — the replacement
// for "just create indexes on every boot", which cannot express data changes or
// track what has run.
type Migration struct {
	Version int
	Name    string
	Up      func(ctx context.Context, db *mongo.Database) error
}

// migrations is the ordered ledger. Append new versions; never edit or reorder
// a migration that has already shipped.
var migrations = []Migration{
	{Version: 1, Name: "create_core_indexes", Up: createCoreIndexes},
	{Version: 2, Name: "canonical_money_and_checkout_idempotency", Up: canonicalMoneyAndCheckoutIdempotency},
	{Version: 3, Name: "payment_reference_indexes", Up: createPaymentReferenceIndexes},
	{Version: 4, Name: "growth_features_and_catalog_indexes", Up: createGrowthFeatureIndexes},
	{Version: 5, Name: "seller_storefronts_and_follows", Up: createSellerStorefrontIndexes},
	{Version: 6, Name: "coupon_ownership_and_reservations", Up: migrateCouponOwnershipAndReservations},
	{Version: 7, Name: "coupon_stacking_groups", Up: migrateCouponStackingGroups},
	{Version: 8, Name: "storefront_trust_follow_rewards_and_fanout", Up: migrateStorefrontTrustAndFanout},
	{Version: 9, Name: "admin_operations_audit_and_coupon_attribution", Up: migrateAdminOperations},
	{Version: 10, Name: "quarantine_invalid_product_prices", Up: quarantineInvalidProductPrices},
	{Version: 11, Name: "query_scale_readiness_and_schema_validation", Up: migrateQueryScaleReadiness},
	{Version: 12, Name: "stock_reservations_and_payment_event_idempotency", Up: migrateStockReservations},
	{Version: 13, Name: "inventory_visibility_and_movement_ledger", Up: migrateInventoryVisibility},
	{Version: 14, Name: "provider_refund_reconciliation", Up: migrateProviderRefundReconciliation},
	{Version: 15, Name: "leased_refund_reconciliation", Up: migrateLeasedRefundReconciliation},
	{Version: 16, Name: "optimize_refund_reconciliation_claim", Up: migrateOptimizedRefundReconciliationClaim},
	{Version: 17, Name: "legacy_address_book", Up: migrateLegacyAddressBook},
	{Version: 18, Name: "account_codes", Up: migrateAccountCodes},
	{Version: 19, Name: "restock_alerts", Up: migrateRestockAlerts},
	{Version: 20, Name: "product_questions", Up: migrateProductQuestions},
	{Version: 21, Name: "flash_sales", Up: migrateFlashSales},
	{Version: 22, Name: "push_notifications", Up: migratePush},
	{Version: 23, Name: "seller_payouts", Up: migratePayouts},
	{Version: 24, Name: "wishlist_deals", Up: migrateWishlistDeals},
	{Version: 25, Name: "sales_report", Up: migrateSalesReport},
	{Version: 26, Name: "content_reports", Up: migrateContentReports},
	{Version: 27, Name: "chat", Up: migrateChat},
	{Version: 28, Name: "returns", Up: migrateReturns},
	{Version: 29, Name: "returns_admin", Up: migrateReturnsAdmin},
	{Version: 30, Name: "inventory_restock", Up: migrateInventoryRestock},
	{Version: 31, Name: "query_tuning", Up: migrateQueryTuning},
	{Version: 32, Name: "sales_projection", Up: migrateSalesProjection},
	{Version: 33, Name: "recommendations", Up: migrateRecommendations},
	{Version: 34, Name: "parcel_tracking", Up: migrateParcelTracking},
	{Version: 35, Name: "review_replies", Up: migrateReviewReplies},
	{Version: 36, Name: "search_suggestions", Up: migrateSearchSuggestions},
	{Version: 37, Name: "order_emails", Up: migrateOrderEmails},
	{Version: 38, Name: "review_votes", Up: migrateReviewVotes},
	{Version: 39, Name: "stock_alerts", Up: migrateStockAlerts},
	{Version: 40, Name: "hidden_products", Up: migrateHiddenProducts},
	{Version: 41, Name: "shop_staff", Up: migrateShopStaff},
	{Version: 42, Name: "review_reminders", Up: migrateReviewReminders},
	{Version: 43, Name: "scheduled_products", Up: migrateScheduledProducts},
	{Version: 44, Name: "coupon_wallet", Up: migrateCouponWallet},
	{Version: 45, Name: "shop_news", Up: migrateShopNews},
	{Version: 46, Name: "deleted_account_support", Up: migrateDeletedAccountSupport},
	{Version: 47, Name: "cart_reminders", Up: migrateCartReminders},
	{Version: 48, Name: "product_bundles", Up: migrateBundles},
	{Version: 49, Name: "loyalty_points", Up: migratePoints},
	{Version: 50, Name: "expiry_reminders", Up: migrateExpiryReminders},
	{Version: 51, Name: "points_report", Up: migratePointsReport},
	{Version: 52, Name: "ship_alerts", Up: migrateShipAlerts},
	{Version: 53, Name: "wishlist_shares", Up: migrateWishlistShares},
	{Version: 54, Name: "shop_refunds", Up: migrateShopRefunds},
}

func migrateOptimizedRefundReconciliationClaim(
	ctx context.Context,
	db *mongo.Database,
) error {
	for _, spec := range optimizedRefundReconciliationIndexes() {
		if _, err := db.Collection(spec.collection).Indexes().CreateOne(ctx, spec.model); err != nil {
			return fmt.Errorf("create optimized refund reconciliation index: %w", err)
		}
	}
	if err := db.Collection("refund_requests").Indexes().DropOne(
		ctx,
		"refund_reconciliation_claim",
	); err != nil {
		var commandError mongo.CommandError
		if !errors.As(err, &commandError) || commandError.Code != 27 {
			return fmt.Errorf("drop superseded refund reconciliation index: %w", err)
		}
	}
	return nil
}

func optimizedRefundReconciliationIndexes() []collectionIndexSpec {
	return []collectionIndexSpec{{
		collection: "refund_requests",
		model: mongo.IndexModel{
			Keys: bson.D{
				{Key: "status", Value: 1},
				{Key: "next_reconcile_at", Value: 1},
				{Key: "_id", Value: 1},
				{Key: "reconcile_lease_until", Value: 1},
			},
			Options: options.Index().
				SetName("refund_reconciliation_claim_v2").
				SetPartialFilterExpression(bson.M{
					"status":             model.RefundStatusApprovedPendingProvider,
					"provider_refund_id": bson.M{"$type": "string"},
				}),
		},
	}}
}

func migrateLeasedRefundReconciliation(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("refund_requests").UpdateMany(
		ctx,
		bson.M{
			"status":             model.RefundStatusApprovedPendingProvider,
			"provider_refund_id": bson.M{"$type": "string", "$ne": ""},
			"next_reconcile_at":  bson.M{"$exists": false},
		},
		bson.A{bson.M{"$set": bson.M{"next_reconcile_at": "$updated_at"}}},
	); err != nil {
		return fmt.Errorf("backfill refund reconciliation schedule: %w", err)
	}
	for _, spec := range refundReconciliationIndexes() {
		if _, err := db.Collection(spec.collection).Indexes().CreateOne(ctx, spec.model); err != nil {
			return fmt.Errorf("create leased refund reconciliation index: %w", err)
		}
	}
	if err := db.RunCommand(ctx, bson.D{
		{Key: "collMod", Value: "refund_requests"},
		{Key: "validator", Value: bson.M{"$jsonSchema": refundRequestSchema()}},
		{Key: "validationLevel", Value: "moderate"},
		{Key: "validationAction", Value: "warn"},
	}).Err(); err != nil {
		return fmt.Errorf("update leased refund validator: %w", err)
	}
	return nil
}

func refundReconciliationIndexes() []collectionIndexSpec {
	return []collectionIndexSpec{{
		collection: "refund_requests",
		model: mongo.IndexModel{
			Keys: bson.D{
				{Key: "status", Value: 1},
				{Key: "next_reconcile_at", Value: 1},
				{Key: "reconcile_lease_until", Value: 1},
				{Key: "_id", Value: 1},
			},
			Options: options.Index().
				SetName("refund_reconciliation_claim").
				SetPartialFilterExpression(bson.M{
					"status":             model.RefundStatusApprovedPendingProvider,
					"provider_refund_id": bson.M{"$type": "string"},
				}),
		},
	}}
}

func migrateProviderRefundReconciliation(
	ctx context.Context,
	db *mongo.Database,
) error {
	if _, err := db.Collection("payment_webhook_events").UpdateMany(
		ctx,
		bson.M{"kind": bson.M{"$exists": false}},
		bson.M{"$set": bson.M{"kind": "payment"}},
	); err != nil {
		return fmt.Errorf("backfill provider event kind: %w", err)
	}
	if err := backfillRefundProviderIdentity(ctx, db); err != nil {
		return err
	}
	for _, spec := range providerRefundIndexes() {
		if _, err := db.Collection(spec.collection).Indexes().CreateOne(
			ctx,
			spec.model,
		); err != nil {
			return fmt.Errorf("create %s provider refund index: %w", spec.collection, err)
		}
	}
	if err := db.RunCommand(ctx, bson.D{
		{Key: "collMod", Value: "payment_webhook_events"},
		{Key: "validator", Value: bson.M{"$jsonSchema": providerWebhookEventSchema()}},
		{Key: "validationLevel", Value: "strict"},
		{Key: "validationAction", Value: "error"},
	}).Err(); err != nil {
		return fmt.Errorf("update provider webhook validator: %w", err)
	}
	if err := db.RunCommand(ctx, bson.D{
		{Key: "collMod", Value: "refund_requests"},
		{Key: "validator", Value: bson.M{"$jsonSchema": refundRequestSchema()}},
		{Key: "validationLevel", Value: "moderate"},
		{Key: "validationAction", Value: "warn"},
	}).Err(); err != nil {
		return fmt.Errorf("update refund request validator: %w", err)
	}
	return nil
}

func backfillRefundProviderIdentity(ctx context.Context, db *mongo.Database) error {
	cursor, err := db.Collection("refund_requests").Find(
		ctx,
		bson.M{"$or": bson.A{
			bson.M{"amount_satang": bson.M{"$exists": false}},
			bson.M{"payment_provider": bson.M{"$exists": false}},
			bson.M{"payment_reference": bson.M{"$exists": false}},
		}},
		options.Find().SetProjection(bson.M{"_id": 1, "order_id": 1}),
	)
	if err != nil {
		return fmt.Errorf("find legacy refund requests: %w", err)
	}
	defer cursor.Close(ctx)
	type legacyRefund struct {
		ID      model.ID `bson:"_id"`
		OrderID model.ID `bson:"order_id"`
	}
	for cursor.Next(ctx) {
		var request legacyRefund
		if err := cursor.Decode(&request); err != nil {
			return fmt.Errorf("decode legacy refund request: %w", err)
		}
		var order model.Order
		if err := db.Collection("orders").FindOne(
			ctx,
			bson.M{"_id": request.OrderID},
			options.FindOne().SetProjection(bson.M{
				"total_satang": 1, "payment_provider": 1, "payment_reference": 1,
			}),
		).Decode(&order); err != nil {
			if errors.Is(err, mongo.ErrNoDocuments) {
				continue
			}
			return fmt.Errorf("find order for legacy refund request: %w", err)
		}
		if _, err := db.Collection("refund_requests").UpdateOne(
			ctx,
			bson.M{"_id": request.ID},
			bson.M{"$set": bson.M{
				"amount_satang":     order.TotalSatang,
				"currency":          "thb",
				"payment_provider":  order.PaymentProvider,
				"payment_reference": order.PaymentReference,
			}},
		); err != nil {
			return fmt.Errorf("backfill legacy refund request: %w", err)
		}
	}
	if err := cursor.Err(); err != nil {
		return fmt.Errorf("iterate legacy refund requests: %w", err)
	}
	return nil
}

func providerRefundIndexes() []collectionIndexSpec {
	return []collectionIndexSpec{
		{
			collection: "refund_requests",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "payment_provider", Value: 1},
					{Key: "provider_refund_id", Value: 1},
				},
				Options: options.Index().
					SetName("refund_provider_reference").
					SetUnique(true).
					SetPartialFilterExpression(bson.M{
						"provider_refund_id": bson.M{"$type": "string"},
					}),
			},
		},
		{
			collection: "refund_requests",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "status", Value: 1},
					{Key: "updated_at", Value: 1},
					{Key: "_id", Value: 1},
				},
				Options: options.Index().SetName("refund_status_updated"),
			},
		},
		{
			collection: "payment_webhook_events",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "kind", Value: 1},
					{Key: "reference", Value: 1},
					{Key: "received_at", Value: -1},
				},
				Options: options.Index().SetName("provider_event_kind_reference"),
			},
		},
	}
}

func providerWebhookEventSchema() bson.M {
	return bson.M{
		"bsonType": "object",
		"required": bson.A{
			"_id", "provider", "kind", "reference", "status", "received_at", "purge_at",
		},
		"properties": bson.M{
			"_id":       bson.M{"bsonType": "string", "minLength": 1, "maxLength": 255},
			"provider":  bson.M{"bsonType": "string", "minLength": 1, "maxLength": 32},
			"kind":      bson.M{"enum": bson.A{"payment", "refund"}},
			"reference": bson.M{"bsonType": "string", "minLength": 1, "maxLength": 255},
			"status": bson.M{"enum": bson.A{
				model.PaymentStatusPaid,
				model.PaymentStatusFailed,
				model.RefundProviderStatusPending,
				model.RefundProviderStatusRequiresAction,
				model.RefundProviderStatusSucceeded,
				model.RefundProviderStatusCanceled,
			}},
			"received_at": bson.M{"bsonType": "date"},
			"purge_at":    bson.M{"bsonType": "date"},
		},
	}
}

func refundRequestSchema() bson.M {
	return bson.M{
		"bsonType": "object",
		"required": bson.A{
			"_id", "order_id", "customer_id", "reason", "status",
			"amount_satang", "currency", "payment_provider", "payment_reference",
			"created_at", "updated_at",
		},
		"properties": bson.M{
			"_id":              bson.M{"bsonType": "objectId"},
			"order_id":         bson.M{"bsonType": "objectId"},
			"customer_id":      bson.M{"bsonType": "objectId"},
			"amount_satang":    bson.M{"bsonType": bson.A{"int", "long"}, "minimum": 1},
			"currency":         bson.M{"bsonType": "string", "minLength": 3, "maxLength": 3},
			"payment_provider": bson.M{"bsonType": "string", "minLength": 1, "maxLength": 32},
			"payment_reference": bson.M{
				"bsonType": "string", "minLength": 1, "maxLength": 255,
			},
			"provider_refund_id": bson.M{"bsonType": "string", "maxLength": 255},
			"provider_status": bson.M{"enum": bson.A{
				model.RefundProviderStatusPending,
				model.RefundProviderStatusRequiresAction,
				model.RefundProviderStatusSucceeded,
				model.RefundProviderStatusFailed,
				model.RefundProviderStatusCanceled,
			}},
			"status": bson.M{"enum": bson.A{
				model.RefundStatusPending,
				model.RefundStatusManualReview,
				model.RefundStatusApprovedPendingProvider,
				model.RefundStatusProviderFailed,
				model.RefundStatusRejected,
				model.RefundStatusCompleted,
			}},
			"provider_requested_at": bson.M{"bsonType": "date"},
			"next_reconcile_at":     bson.M{"bsonType": "date"},
			"reconcile_attempts": bson.M{
				"bsonType": bson.A{"int", "long"}, "minimum": 0,
			},
			"reconcile_lease_until": bson.M{"bsonType": "date"},
			"reconcile_worker_id": bson.M{
				"bsonType": "string", "maxLength": 255,
			},
			"last_reconcile_error": bson.M{
				"bsonType": "string", "maxLength": 1000,
			},
			"completed_at": bson.M{"bsonType": "date"},
			"created_at":   bson.M{"bsonType": "date"},
			"updated_at":   bson.M{"bsonType": "date"},
		},
	}
}

func migrateInventoryVisibility(
	ctx context.Context,
	db *mongo.Database,
) error {
	for _, spec := range inventoryVisibilityIndexes() {
		if _, err := db.Collection(spec.collection).Indexes().CreateOne(
			ctx,
			spec.model,
		); err != nil {
			return err
		}
	}
	for _, spec := range inventoryVisibilityValidators() {
		if err := db.RunCommand(ctx, bson.D{
			{Key: "collMod", Value: spec.collection},
			{Key: "validator", Value: bson.M{"$jsonSchema": spec.schema}},
			{Key: "validationLevel", Value: "strict"},
			{Key: "validationAction", Value: "error"},
		}).Err(); err != nil {
			return err
		}
	}
	return nil
}

// migrateInventoryRestock reapplies the inventory ledger validator, whose
// movement types now include restocked returns.
func migrateInventoryRestock(ctx context.Context, db *mongo.Database) error {
	for _, spec := range inventoryVisibilityValidators() {
		if err := db.RunCommand(ctx, bson.D{
			{Key: "collMod", Value: spec.collection},
			{Key: "validator", Value: bson.M{"$jsonSchema": spec.schema}},
			{Key: "validationLevel", Value: "strict"},
			{Key: "validationAction", Value: "error"},
		}).Err(); err != nil {
			return err
		}
	}
	return nil
}

func inventoryVisibilityIndexes() []collectionIndexSpec {
	return []collectionIndexSpec{
		{
			collection: "checkout_requests",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "user_id", Value: 1},
					{Key: "order_ids", Value: 1},
				},
				Options: options.Index().SetName("checkout_customer_order"),
			},
		},
		{
			collection: "inventory_movements",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "seller_id", Value: 1},
					{Key: "created_at", Value: -1},
					{Key: "_id", Value: -1},
				},
				Options: options.Index().SetName("inventory_movement_seller_created"),
			},
		},
		{
			collection: "inventory_movements",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "reservation_id", Value: 1},
					{Key: "type", Value: 1},
				},
				Options: options.Index().
					SetName("inventory_movement_reservation_type").
					SetUnique(true),
			},
		},
	}
}

func inventoryVisibilityValidators() []collectionValidatorSpec {
	return []collectionValidatorSpec{
		{
			collection: "inventory_movements",
			schema: bson.M{
				"bsonType": "object",
				"required": bson.A{
					"_id", "reservation_id", "checkout_id", "seller_id",
					"product_id", "product_name", "quantity", "delta",
					"type", "reason", "created_at",
				},
				"properties": bson.M{
					"_id":            bson.M{"bsonType": "objectId"},
					"reservation_id": bson.M{"bsonType": "objectId"},
					"checkout_id":    bson.M{"bsonType": "objectId"},
					"seller_id":      bson.M{"bsonType": "objectId"},
					"product_id":     bson.M{"bsonType": "objectId"},
					"product_name":   bson.M{"bsonType": "string", "minLength": 1, "maxLength": 200},
					"variant_id":     bson.M{"bsonType": "string", "maxLength": 64},
					"quantity":       bson.M{"bsonType": bson.A{"int", "long"}, "minimum": 1, "maximum": 99},
					"delta":          bson.M{"bsonType": bson.A{"int", "long"}, "minimum": -99, "maximum": 99},
					"type": bson.M{"enum": bson.A{
						model.InventoryMovementReserved,
						model.InventoryMovementCommitted,
						model.InventoryMovementReleased,
						model.InventoryMovementRestocked,
					}},
					"reason":     bson.M{"bsonType": "string", "minLength": 1, "maxLength": 64},
					"created_at": bson.M{"bsonType": "date"},
				},
			},
		},
	}
}

func migrateStockReservations(
	ctx context.Context,
	db *mongo.Database,
) error {
	for _, spec := range stockReservationIndexes() {
		if _, err := db.Collection(spec.collection).Indexes().CreateOne(
			ctx,
			spec.model,
		); err != nil {
			return err
		}
	}
	for _, spec := range stockReservationValidators() {
		if err := db.RunCommand(ctx, bson.D{
			{Key: "collMod", Value: spec.collection},
			{Key: "validator", Value: bson.M{"$jsonSchema": spec.schema}},
			{Key: "validationLevel", Value: "strict"},
			{Key: "validationAction", Value: "error"},
		}).Err(); err != nil {
			return err
		}
	}
	return nil
}

func stockReservationIndexes() []collectionIndexSpec {
	return []collectionIndexSpec{
		{
			collection: "stock_reservations",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "checkout_id", Value: 1},
					{Key: "product_id", Value: 1},
					{Key: "variant_id", Value: 1},
				},
				Options: options.Index().
					SetName("stock_reservation_checkout_line").
					SetUnique(true),
			},
		},
		{
			collection: "stock_reservations",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "status", Value: 1},
					{Key: "expires_at", Value: 1},
					{Key: "checkout_id", Value: 1},
				},
				Options: options.Index().SetName("stock_reservation_expiry"),
			},
		},
		{
			collection: "stock_reservations",
			model: mongo.IndexModel{
				Keys:    bson.D{{Key: "checkout_id", Value: 1}, {Key: "status", Value: 1}},
				Options: options.Index().SetName("stock_reservation_checkout_status"),
			},
		},
		{
			collection: "stock_reservations",
			model: mongo.IndexModel{
				Keys: bson.D{{Key: "purge_at", Value: 1}},
				Options: options.Index().
					SetName("stock_reservation_purge").
					SetExpireAfterSeconds(0),
			},
		},
		{
			collection: "payment_webhook_events",
			model: mongo.IndexModel{
				Keys: bson.D{{Key: "purge_at", Value: 1}},
				Options: options.Index().
					SetName("payment_webhook_event_purge").
					SetExpireAfterSeconds(0),
			},
		},
		{
			collection: "payment_webhook_events",
			model: mongo.IndexModel{
				Keys:    bson.D{{Key: "reference", Value: 1}, {Key: "received_at", Value: -1}},
				Options: options.Index().SetName("payment_webhook_reference_received"),
			},
		},
	}
}

func stockReservationValidators() []collectionValidatorSpec {
	return []collectionValidatorSpec{
		{
			collection: "stock_reservations",
			schema: bson.M{
				"bsonType": "object",
				"required": bson.A{
					"_id", "checkout_id", "user_id", "product_id", "quantity",
					"status", "expires_at", "created_at", "updated_at",
				},
				"properties": bson.M{
					"_id":         bson.M{"bsonType": "objectId"},
					"checkout_id": bson.M{"bsonType": "objectId"},
					"user_id":     bson.M{"bsonType": "objectId"},
					"product_id":  bson.M{"bsonType": "objectId"},
					"variant_id":  bson.M{"bsonType": "string", "maxLength": 64},
					"quantity":    bson.M{"bsonType": bson.A{"int", "long"}, "minimum": 1, "maximum": 99},
					"status": bson.M{"enum": bson.A{
						model.StockReservationReserved,
						model.StockReservationCommitted,
						model.StockReservationReleased,
					}},
					"reason":     bson.M{"bsonType": "string", "maxLength": 64},
					"expires_at": bson.M{"bsonType": "date"},
					"purge_at":   bson.M{"bsonType": "date"},
					"created_at": bson.M{"bsonType": "date"},
					"updated_at": bson.M{"bsonType": "date"},
				},
			},
		},
		{
			collection: "payment_webhook_events",
			schema: bson.M{
				"bsonType": "object",
				"required": bson.A{
					"_id", "provider", "reference", "status", "received_at", "purge_at",
				},
				"properties": bson.M{
					"_id":         bson.M{"bsonType": "string", "minLength": 1, "maxLength": 255},
					"provider":    bson.M{"bsonType": "string", "minLength": 1, "maxLength": 32},
					"reference":   bson.M{"bsonType": "string", "minLength": 1, "maxLength": 255},
					"status":      bson.M{"enum": bson.A{model.PaymentStatusPaid, model.PaymentStatusFailed}},
					"received_at": bson.M{"bsonType": "date"},
					"purge_at":    bson.M{"bsonType": "date"},
				},
			},
		},
	}
}

type collectionIndexSpec struct {
	collection string
	model      mongo.IndexModel
}

type collectionValidatorSpec struct {
	collection string
	schema     bson.M
}

// migrateQueryScaleReadiness aligns compound indexes with the repository's
// equality + sort/range query shapes. Validators intentionally start in
// moderate/warn mode so existing production documents can be audited before a
// later migration promotes them to strict/error enforcement.
func migrateQueryScaleReadiness(
	ctx context.Context,
	db *mongo.Database,
) error {
	now := time.Now().UTC()
	if _, err := db.Collection("users").UpdateMany(
		ctx,
		bson.M{"$or": bson.A{
			bson.M{"created_at": bson.M{"$exists": false}},
			bson.M{"updated_at": bson.M{"$exists": false}},
		}},
		mongo.Pipeline{bson.D{{Key: "$set", Value: bson.M{
			"created_at": bson.M{"$ifNull": bson.A{"$created_at", now}},
			"updated_at": bson.M{"$ifNull": bson.A{
				"$updated_at",
				bson.M{"$ifNull": bson.A{"$created_at", now}},
			}},
		}}}},
	); err != nil {
		return err
	}
	for _, spec := range queryScaleReadinessIndexes() {
		if _, err := db.Collection(spec.collection).Indexes().CreateOne(
			ctx,
			spec.model,
		); err != nil {
			return err
		}
	}
	for _, spec := range queryScaleReadinessValidators() {
		if err := db.RunCommand(ctx, bson.D{
			{Key: "collMod", Value: spec.collection},
			{Key: "validator", Value: bson.M{"$jsonSchema": spec.schema}},
			{Key: "validationLevel", Value: "moderate"},
			{Key: "validationAction", Value: "warn"},
		}).Err(); err != nil {
			return err
		}
	}
	return nil
}

func queryScaleReadinessIndexes() []collectionIndexSpec {
	return []collectionIndexSpec{
		{
			collection: "products",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "seller_id", Value: 1},
					{Key: "updated_at", Value: -1},
					{Key: "_id", Value: -1},
				},
				Options: options.Index().SetName("seller_products_updated"),
			},
		},
		{
			collection: "notifications",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "user_id", Value: 1},
					{Key: "created_at", Value: -1},
					{Key: "_id", Value: -1},
				},
				Options: options.Index().SetName("notification_recipient_created"),
			},
		},
		{
			collection: "orders",
			model: mongo.IndexModel{
				Keys:    bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}},
				Options: options.Index().SetName("admin_orders_created"),
			},
		},
		{
			collection: "orders",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "seller_id", Value: 1},
					{Key: "payment_status", Value: 1},
					{Key: "created_at", Value: -1},
				},
				Options: options.Index().SetName("seller_paid_orders_created"),
			},
		},
		{
			collection: "orders",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "customer_id", Value: 1},
					{Key: "status", Value: 1},
					{Key: "items.product_id", Value: 1},
				},
				Options: options.Index().SetName("customer_delivered_product"),
			},
		},
		{
			collection: "orders",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "customer_id", Value: 1},
					{Key: "status", Value: 1},
					{Key: "delivered_at", Value: -1},
				},
				Options: options.Index().SetName("customer_delivered_at"),
			},
		},
		{
			collection: "seller_profiles",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "status", Value: 1},
					{Key: "created_at", Value: -1},
					{Key: "_id", Value: -1},
				},
				Options: options.Index().SetName("seller_profiles_status_created"),
			},
		},
		{
			collection: "seller_profiles",
			model: mongo.IndexModel{
				Keys: bson.D{
					{Key: "status", Value: 1},
					{Key: "shop_name", Value: 1},
					{Key: "_id", Value: 1},
				},
				Options: options.Index().SetName("seller_profiles_status_name"),
			},
		},
		{
			collection: "support_tickets",
			model: mongo.IndexModel{
				Keys:    bson.D{{Key: "updated_at", Value: -1}, {Key: "_id", Value: -1}},
				Options: options.Index().SetName("support_updated"),
			},
		},
		{
			collection: "refund_requests",
			model: mongo.IndexModel{
				Keys:    bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}},
				Options: options.Index().SetName("refund_created"),
			},
		},
	}
}

func queryScaleReadinessValidators() []collectionValidatorSpec {
	numericTypes := bson.A{"int", "long", "double", "decimal"}
	return []collectionValidatorSpec{
		{
			collection: "users",
			schema: bson.M{
				"bsonType": "object",
				"required": bson.A{"_id", "email", "role", "created_at", "updated_at"},
				"properties": bson.M{
					"_id":   bson.M{"bsonType": "objectId"},
					"email": bson.M{"bsonType": "string", "minLength": 3, "maxLength": 254},
					"role": bson.M{
						"bsonType": "array", "minItems": 1, "maxItems": 10,
						"items": bson.M{"bsonType": "string"},
					},
					"created_at": bson.M{"bsonType": "date"},
					"updated_at": bson.M{"bsonType": "date"},
				},
			},
		},
		{
			collection: "products",
			schema: bson.M{
				"bsonType": "object",
				"required": bson.A{
					"_id", "seller_id", "name", "price_satang", "stock",
					"created_at", "updated_at",
				},
				"properties": bson.M{
					"_id":          bson.M{"bsonType": "objectId"},
					"seller_id":    bson.M{"bsonType": "objectId"},
					"name":         bson.M{"bsonType": "string", "minLength": 1, "maxLength": 200},
					"price_satang": bson.M{"bsonType": numericTypes, "minimum": model.ProductMinPriceSatang},
					"stock":        bson.M{"bsonType": bson.A{"int", "long"}, "minimum": 0},
					"images": bson.M{
						"bsonType": "array", "maxItems": 20,
						"items": bson.M{"bsonType": "string"},
					},
					"variants":   bson.M{"bsonType": "array", "maxItems": 100},
					"created_at": bson.M{"bsonType": "date"},
					"updated_at": bson.M{"bsonType": "date"},
				},
			},
		},
		{
			collection: "orders",
			schema: bson.M{
				"bsonType": "object",
				"required": bson.A{
					"_id", "customer_id", "seller_id", "items", "total_satang",
					"status", "payment_status", "created_at", "updated_at",
				},
				"properties": bson.M{
					"_id":          bson.M{"bsonType": "objectId"},
					"customer_id":  bson.M{"bsonType": "objectId"},
					"seller_id":    bson.M{"bsonType": "objectId"},
					"items":        bson.M{"bsonType": "array", "minItems": 1, "maxItems": 100},
					"total_satang": bson.M{"bsonType": numericTypes, "minimum": 0},
					"status": bson.M{"enum": bson.A{
						model.OrderStatusPendingPayment, model.OrderStatusPaid,
						model.OrderStatusProcessing, model.OrderStatusShipped,
						model.OrderStatusDelivered, model.OrderStatusCancelled,
						model.OrderStatusRefunded,
					}},
					"payment_status": bson.M{"enum": bson.A{
						model.PaymentStatusPending, model.PaymentStatusPaid,
						model.PaymentStatusFailed, model.PaymentStatusRefunded,
					}},
					"created_at": bson.M{"bsonType": "date"},
					"updated_at": bson.M{"bsonType": "date"},
				},
			},
		},
		{
			collection: "support_tickets",
			schema: bson.M{
				"bsonType": "object",
				"required": bson.A{
					"_id", "customer_id", "subject", "status", "messages",
					"created_at", "updated_at",
				},
				"properties": bson.M{
					"_id":         bson.M{"bsonType": "objectId"},
					"customer_id": bson.M{"bsonType": "objectId"},
					"subject":     bson.M{"bsonType": "string", "minLength": 1, "maxLength": 200},
					"status": bson.M{"enum": bson.A{
						model.TicketStatusOpen, model.TicketStatusInProgress,
						model.TicketStatusResolved, model.TicketStatusClosed,
					}},
					"messages":   bson.M{"bsonType": "array", "maxItems": 200},
					"created_at": bson.M{"bsonType": "date"},
					"updated_at": bson.M{"bsonType": "date"},
				},
			},
		},
	}
}

func quarantineInvalidProductPrices(
	ctx context.Context,
	db *mongo.Database,
) error {
	products := db.Collection("products")
	quarantine := db.Collection("product_quarantine")
	filter := invalidProductPriceFilter()

	cursor, err := products.Find(ctx, filter)
	if err != nil {
		return err
	}
	defer cursor.Close(ctx)

	var invalidProducts []bson.M
	if err := cursor.All(ctx, &invalidProducts); err != nil {
		return err
	}
	for _, product := range invalidProducts {
		productID, ok := product["_id"].(bson.ObjectID)
		if !ok {
			return fmt.Errorf("invalid product is missing an ObjectID _id")
		}
		if _, err := quarantine.UpdateOne(
			ctx,
			bson.M{"_id": productID},
			bson.M{"$setOnInsert": bson.M{
				"source_collection": "products",
				"reason":            "invalid_price_satang",
				"document":          product,
				"quarantined_at":    time.Now().UTC(),
			}},
			options.UpdateOne().SetUpsert(true),
		); err != nil {
			return err
		}

		deleteFilter := invalidProductPriceFilter()
		deleteFilter["_id"] = productID
		if _, err := products.DeleteOne(ctx, deleteFilter); err != nil {
			return err
		}
	}
	return nil
}

func invalidProductPriceFilter() bson.M {
	variantPriceConditions := bson.A{
		bson.M{"price_satang": bson.M{"$not": bson.M{"$type": "number"}}},
		bson.M{"price_satang": bson.M{"$lt": model.ProductMinPriceSatang}},
		bson.M{"price_satang": bson.M{"$gt": model.ProductMaxPriceSatang}},
	}
	return bson.M{"$or": bson.A{
		bson.M{"price_satang": bson.M{"$not": bson.M{"$type": "number"}}},
		bson.M{"price_satang": bson.M{"$lt": model.ProductMinPriceSatang}},
		bson.M{"price_satang": bson.M{"$gt": model.ProductMaxPriceSatang}},
		bson.M{"variants": bson.M{"$elemMatch": bson.M{
			"$or": variantPriceConditions,
		}}},
	}}
}

func migrateAdminOperations(
	ctx context.Context,
	db *mongo.Database,
) error {
	// Existing administrators are the bootstrap trust boundary. Newly-created
	// accounts receive only "admin", so they cannot recursively grant access.
	if _, err := db.Collection("users").UpdateMany(
		ctx,
		bson.M{"role": "admin"},
		bson.M{"$addToSet": bson.M{"role": "admin_manager"}},
	); err != nil {
		return err
	}
	if _, err := db.Collection("coupons").UpdateMany(
		ctx,
		bson.M{
			"owner_type":    model.CouponOwnerSeller,
			"created_by_id": bson.M{"$exists": false},
		},
		mongo.Pipeline{bson.D{{Key: "$set", Value: bson.M{
			"created_by_id":   "$owner_id",
			"created_by_role": "seller",
		}}}},
	); err != nil {
		return err
	}
	if _, err := db.Collection("coupons").UpdateMany(
		ctx,
		bson.M{
			"owner_type":      model.CouponOwnerPlatform,
			"created_by_role": bson.M{"$exists": false},
		},
		bson.M{"$set": bson.M{"created_by_role": "legacy_unknown"}},
	); err != nil {
		return err
	}

	specs := []struct {
		collection string
		model      mongo.IndexModel
	}{
		{"orders", mongo.IndexModel{
			Keys: bson.D{
				{Key: "status", Value: 1},
				{Key: "created_at", Value: -1},
				{Key: "_id", Value: -1},
			},
			Options: options.Index().SetName("admin_orders_status_created"),
		}},
		{"orders", mongo.IndexModel{
			Keys: bson.D{
				{Key: "payment_status", Value: 1},
				{Key: "created_at", Value: -1},
				{Key: "_id", Value: -1},
			},
			Options: options.Index().SetName("admin_orders_payment_created"),
		}},
		{"orders", mongo.IndexModel{
			Keys: bson.D{
				{Key: "status", Value: 1},
				{Key: "payment_status", Value: 1},
				{Key: "created_at", Value: -1},
				{Key: "_id", Value: -1},
			},
			Options: options.Index().SetName("admin_orders_status_payment_created"),
		}},
		{"coupon_redemptions", mongo.IndexModel{
			Keys: bson.D{
				{Key: "coupon_id", Value: 1},
				{Key: "status", Value: 1},
				{Key: "created_at", Value: -1},
				{Key: "_id", Value: -1},
			},
			Options: options.Index().SetName("admin_coupon_usage_created"),
		}},
		{"admin_audit_logs", mongo.IndexModel{
			Keys:    bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}},
			Options: options.Index().SetName("admin_audit_created"),
		}},
		{"admin_audit_logs", mongo.IndexModel{
			Keys: bson.D{
				{Key: "actor_id", Value: 1},
				{Key: "created_at", Value: -1},
			},
			Options: options.Index().SetName("admin_audit_actor_created"),
		}},
		{"admin_audit_logs", mongo.IndexModel{
			Keys: bson.D{
				{Key: "request_id", Value: 1},
				{Key: "created_at", Value: -1},
			},
			Options: options.Index().
				SetName("admin_audit_request_created").
				SetPartialFilterExpression(bson.M{
					"request_id": bson.M{"$type": "string"},
				}),
		}},
		{"admin_audit_logs", mongo.IndexModel{
			Keys: bson.D{
				{Key: "trace_id", Value: 1},
				{Key: "created_at", Value: -1},
			},
			Options: options.Index().
				SetName("admin_audit_trace_created").
				SetPartialFilterExpression(bson.M{
					"trace_id": bson.M{"$type": "string"},
				}),
		}},
	}
	for _, spec := range specs {
		if _, err := db.Collection(spec.collection).
			Indexes().
			CreateOne(ctx, spec.model); err != nil {
			return err
		}
	}
	return nil
}

func migrateStorefrontTrustAndFanout(
	ctx context.Context,
	db *mongo.Database,
) error {
	bannedCursor, err := db.Collection("users").Find(
		ctx,
		bson.M{"banned": true},
		options.Find().SetProjection(bson.M{"_id": 1}),
	)
	if err != nil {
		return err
	}
	var bannedUsers []struct {
		ID bson.ObjectID `bson:"_id"`
	}
	if err := bannedCursor.All(ctx, &bannedUsers); err != nil {
		bannedCursor.Close(ctx)
		return err
	}
	if err := bannedCursor.Close(ctx); err != nil {
		return err
	}
	if len(bannedUsers) > 0 {
		ids := make([]bson.ObjectID, 0, len(bannedUsers))
		for _, user := range bannedUsers {
			ids = append(ids, user.ID)
		}
		if _, err := db.Collection("seller_profiles").UpdateMany(
			ctx,
			bson.M{"seller_id": bson.M{"$in": ids}},
			bson.M{"$set": bson.M{
				"status":     model.SellerProfileStatusSuspended,
				"updated_at": time.Now().UTC(),
			}},
		); err != nil {
			return err
		}
	}
	if _, err := db.Collection("products").UpdateMany(
		ctx,
		bson.M{"sold_count": bson.M{"$exists": false}},
		bson.M{"$set": bson.M{"sold_count": int64(0)}},
	); err != nil {
		return err
	}
	if _, err := db.Collection("orders").UpdateMany(
		ctx,
		bson.M{"seller_name": bson.M{"$exists": false}},
		mongo.Pipeline{bson.D{{Key: "$set", Value: bson.M{
			"seller_name": bson.M{"$ifNull": bson.A{
				bson.M{"$arrayElemAt": bson.A{"$items.seller_name", 0}},
				"",
			}},
		}}}},
	); err != nil {
		return err
	}

	// Rebuild the paid-sales materialized counter from immutable order lines.
	cursor, err := db.Collection("orders").Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: bson.M{
			"payment_status": model.PaymentStatusPaid,
			"status": bson.M{"$nin": bson.A{
				model.OrderStatusCancelled,
				model.OrderStatusRefunded,
			}},
		}}},
		bson.D{{Key: "$unwind", Value: "$items"}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id":      "$items.product_id",
			"quantity": bson.M{"$sum": "$items.quantity"},
		}}},
	})
	if err != nil {
		return err
	}
	var sold []struct {
		ProductID bson.ObjectID `bson:"_id"`
		Quantity  int64         `bson:"quantity"`
	}
	if err := cursor.All(ctx, &sold); err != nil {
		cursor.Close(ctx)
		return err
	}
	if err := cursor.Close(ctx); err != nil {
		return err
	}
	if len(sold) > 0 {
		writes := make([]mongo.WriteModel, 0, len(sold))
		for _, item := range sold {
			writes = append(writes, mongo.NewUpdateOneModel().
				SetFilter(bson.M{"_id": item.ProductID}).
				SetUpdate(bson.M{"$set": bson.M{"sold_count": item.Quantity}}))
		}
		if _, err := db.Collection("products").BulkWrite(ctx, writes); err != nil {
			return err
		}
	}

	specs := []struct {
		collection string
		model      mongo.IndexModel
	}{
		{"products", mongo.IndexModel{
			Keys: bson.D{
				{Key: "seller_id", Value: 1},
				{Key: "sold_count", Value: -1},
				{Key: "rating_average", Value: -1},
				{Key: "_id", Value: -1},
			},
			Options: options.Index().SetName("seller_storefront_bestsellers"),
		}},
		{"products", mongo.IndexModel{
			Keys: bson.D{
				{Key: "seller_id", Value: 1},
				{Key: "category", Value: 1},
				{Key: "created_at", Value: -1},
				{Key: "_id", Value: -1},
			},
			Options: options.Index().SetName("seller_storefront_category"),
		}},
		{"seller_follows", mongo.IndexModel{
			Keys: bson.D{
				{Key: "seller_id", Value: 1},
				{Key: "notifications_enabled", Value: 1},
				{Key: "user_id", Value: 1},
			},
			Options: options.Index().SetName("seller_follow_fanout"),
		}},
		{"seller_follow_rewards", mongo.IndexModel{
			Keys: bson.D{{Key: "user_id", Value: 1}, {Key: "seller_id", Value: 1}},
			Options: options.Index().
				SetUnique(true).
				SetName("seller_follow_reward_once"),
		}},
		{"seller_follow_rewards", mongo.IndexModel{
			Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "coupon_id", Value: 1}},
			Options: options.Index().SetName("seller_follow_reward_coupon"),
		}},
		{"coupons", mongo.IndexModel{
			Keys: bson.D{
				{Key: "owner_id", Value: 1},
				{Key: "visibility", Value: 1},
				{Key: "active", Value: 1},
				{Key: "starts_at", Value: 1},
				{Key: "ends_at", Value: 1},
			},
			Options: options.Index().SetName("seller_public_vouchers"),
		}},
		{"notification_outbox", mongo.IndexModel{
			Keys: bson.D{{Key: "event_key", Value: 1}},
			Options: options.Index().
				SetUnique(true).
				SetName("notification_outbox_event"),
		}},
		{"notification_outbox", mongo.IndexModel{
			Keys: bson.D{
				{Key: "status", Value: 1},
				{Key: "available_at", Value: 1},
				{Key: "lease_until", Value: 1},
			},
			Options: options.Index().SetName("notification_outbox_claim"),
		}},
		{"notifications", mongo.IndexModel{
			Keys: bson.D{{Key: "user_id", Value: 1}, {Key: "dedupe_key", Value: 1}},
			Options: options.Index().
				SetUnique(true).
				SetName("notification_recipient_dedupe").
				SetPartialFilterExpression(bson.M{
					"dedupe_key": bson.M{"$type": "string"},
				}),
		}},
		{"product_sales_projection_events", mongo.IndexModel{
			Keys:    bson.D{{Key: "created_at", Value: 1}},
			Options: options.Index().SetName("product_sales_projection_created"),
		}},
	}
	for _, spec := range specs {
		if _, err := db.Collection(spec.collection).Indexes().
			CreateOne(ctx, spec.model); err != nil {
			return err
		}
	}
	return nil
}

type migrationRecord struct {
	Version   int       `bson:"_id"`
	Name      string    `bson:"name"`
	AppliedAt time.Time `bson:"applied_at"`
}

// RunMigrations applies every migration not yet recorded, in version order,
// recording each as it succeeds. Instances starting together (API replicas)
// take turns through a lease lock: the first migrates, the others wait, then
// find everything applied.
func RunMigrations(ctx context.Context, db *mongo.Database) error {
	release, err := acquireMigrationLock(ctx, db, migrationLockLease)
	if err != nil {
		return fmt.Errorf("migration lock: %w", err)
	}
	defer release()
	coll := db.Collection("schema_migrations")
	applied, err := appliedVersions(ctx, coll)
	if err != nil {
		return err
	}
	for _, m := range pendingMigrations(applied, migrations) {
		if err := m.Up(ctx, db); err != nil {
			return fmt.Errorf("migration %d (%s): %w", m.Version, m.Name, err)
		}
		if _, err := coll.InsertOne(ctx, migrationRecord{
			Version:   m.Version,
			Name:      m.Name,
			AppliedAt: time.Now(),
		}); err != nil {
			return err
		}
		slog.InfoContext(ctx, "applied migration", "version", m.Version, "name", m.Name)
	}
	return nil
}

func appliedVersions(ctx context.Context, coll *mongo.Collection) (map[int]bool, error) {
	cursor, err := coll.Find(ctx, bson.M{})
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var records []migrationRecord
	if err := cursor.All(ctx, &records); err != nil {
		return nil, err
	}
	applied := make(map[int]bool, len(records))
	for _, r := range records {
		applied[r.Version] = true
	}
	return applied, nil
}

// pendingMigrations returns the not-yet-applied migrations, sorted by version.
// Kept pure (no DB) so it is unit-testable.
func pendingMigrations(applied map[int]bool, all []Migration) []Migration {
	pending := make([]Migration, 0, len(all))
	for _, m := range all {
		if !applied[m.Version] {
			pending = append(pending, m)
		}
	}
	sort.Slice(pending, func(i, j int) bool { return pending[i].Version < pending[j].Version })
	return pending
}

// createCoreIndexes (migration v1) creates the indexes that back the app's read
// patterns. Every query that filters or sorts should be able to use an index;
// without these the queries fall back to full collection scans that degrade as
// data grows.
func createCoreIndexes(ctx context.Context, db *mongo.Database) error {
	specs := []struct {
		collection string
		model      mongo.IndexModel
	}{
		// Unique login key; also enforces one account per email.
		{"users", mongo.IndexModel{
			Keys:    bson.D{{Key: "email", Value: 1}},
			Options: options.Index().SetUnique(true),
		}},
		// Seller dashboard: list a seller's products.
		{"products", mongo.IndexModel{Keys: bson.D{{Key: "seller_id", Value: 1}}}},
		// Storefront default sort (newest first) with no category filter.
		{"products", mongo.IndexModel{Keys: bson.D{{Key: "created_at", Value: -1}}}},
		// Storefront filtered by category and sorted by newest.
		{"products", mongo.IndexModel{Keys: bson.D{
			{Key: "category", Value: 1},
			{Key: "created_at", Value: -1},
		}}},
		// One cart per user; the cart lookup and upsert both key on user_id.
		{"carts", mongo.IndexModel{
			Keys:    bson.D{{Key: "user_id", Value: 1}},
			Options: options.Index().SetUnique(true),
		}},
		// Seller order history, newest first.
		{"orders", mongo.IndexModel{Keys: bson.D{
			{Key: "seller_id", Value: 1},
			{Key: "created_at", Value: -1},
		}}},
		// Customer order history, newest first.
		{"orders", mongo.IndexModel{Keys: bson.D{
			{Key: "customer_id", Value: 1},
			{Key: "created_at", Value: -1},
		}}},
		// Refresh token lookup is by hash; the hash is unique.
		{"refresh_tokens", mongo.IndexModel{
			Keys:    bson.D{{Key: "token_hash", Value: 1}},
			Options: options.Index().SetUnique(true),
		}},
		// Revoke-all-for-user (reuse detection / logout everywhere) filters by user.
		{"refresh_tokens", mongo.IndexModel{Keys: bson.D{{Key: "user_id", Value: 1}}}},
		// TTL index: MongoDB auto-deletes tokens once expires_at passes.
		{"refresh_tokens", mongo.IndexModel{
			Keys:    bson.D{{Key: "expires_at", Value: 1}},
			Options: options.Index().SetExpireAfterSeconds(0),
		}},
	}

	for _, spec := range specs {
		if _, err := db.Collection(spec.collection).Indexes().CreateOne(ctx, spec.model); err != nil {
			return err
		}
	}
	return nil
}

func canonicalMoneyAndCheckoutIdempotency(ctx context.Context, db *mongo.Database) error {
	priceSatangExpression := bson.D{{Key: "$round", Value: bson.A{
		bson.D{{Key: "$multiply", Value: bson.A{"$price", 100}}},
		0,
	}}}
	if _, err := db.Collection("products").UpdateMany(
		ctx,
		bson.M{"price_satang": bson.M{"$exists": false}},
		mongo.Pipeline{bson.D{{Key: "$set", Value: bson.D{{Key: "price_satang", Value: priceSatangExpression}}}}},
	); err != nil {
		return err
	}

	totalSatangExpression := bson.D{{Key: "$round", Value: bson.A{
		bson.D{{Key: "$multiply", Value: bson.A{"$total", 100}}},
		0,
	}}}
	if _, err := db.Collection("orders").UpdateMany(
		ctx,
		bson.M{"total_satang": bson.M{"$exists": false}},
		mongo.Pipeline{bson.D{{Key: "$set", Value: bson.D{
			{Key: "total_satang", Value: totalSatangExpression},
			{Key: "payment_status", Value: bson.D{{Key: "$cond", Value: bson.A{
				bson.D{{Key: "$eq", Value: bson.A{"$status", model.OrderStatusPaid}}},
				model.PaymentStatusPaid,
				model.PaymentStatusPending,
			}}}},
			{Key: "updated_at", Value: "$created_at"},
		}}}},
	); err != nil {
		return err
	}

	_, err := db.Collection("checkout_requests").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "key", Value: 1}},
		Options: options.Index().SetUnique(true),
	})
	return err
}

func createPaymentReferenceIndexes(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("checkout_requests").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "payment_reference", Value: 1}},
		Options: options.Index().
			SetUnique(true).
			SetPartialFilterExpression(bson.M{"payment_reference": bson.M{"$type": "string"}}),
	}); err != nil {
		return err
	}
	_, err := db.Collection("orders").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "payment_reference", Value: 1}},
		Options: options.Index().
			SetPartialFilterExpression(bson.M{"payment_reference": bson.M{"$type": "string"}}),
	})
	return err
}

func createGrowthFeatureIndexes(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("orders").UpdateMany(
		ctx,
		bson.M{"subtotal_satang": bson.M{"$exists": false}},
		mongo.Pipeline{bson.D{{Key: "$set", Value: bson.M{
			"subtotal_satang": "$total_satang",
			"discount_satang": 0,
		}}}},
	); err != nil {
		return err
	}

	specs := []struct {
		collection string
		model      mongo.IndexModel
	}{
		{"products", mongo.IndexModel{
			Keys: bson.D{{Key: "name", Value: "text"}, {Key: "description", Value: "text"}, {Key: "category", Value: "text"}},
			Options: options.Index().
				SetName("product_catalog_text").
				SetWeights(bson.M{"name": 10, "category": 5, "description": 1}),
		}},
		{"products", mongo.IndexModel{
			Keys:    bson.D{{Key: "price_satang", Value: 1}, {Key: "_id", Value: 1}},
			Options: options.Index().SetName("product_price_asc"),
		}},
		{"products", mongo.IndexModel{
			Keys:    bson.D{{Key: "rating_average", Value: -1}, {Key: "rating_count", Value: -1}, {Key: "_id", Value: -1}},
			Options: options.Index().SetName("product_rating"),
		}},
		{"products", mongo.IndexModel{
			Keys:    bson.D{{Key: "wishlist_count", Value: -1}, {Key: "unique_view_count", Value: -1}, {Key: "_id", Value: -1}},
			Options: options.Index().SetName("product_popularity"),
		}},
		{"products", mongo.IndexModel{
			Keys:    bson.D{{Key: "seller_id", Value: 1}, {Key: "stock", Value: 1}},
			Options: options.Index().SetName("seller_low_stock"),
		}},
		{"wishlists", mongo.IndexModel{
			Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "product_id", Value: 1}},
			Options: options.Index().SetUnique(true).SetName("wishlist_user_product"),
		}},
		{"wishlists", mongo.IndexModel{
			Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "created_at", Value: -1}},
			Options: options.Index().SetName("wishlist_user_created"),
		}},
		{"recently_viewed", mongo.IndexModel{
			Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "product_id", Value: 1}},
			Options: options.Index().SetUnique(true).SetName("recent_user_product"),
		}},
		{"recently_viewed", mongo.IndexModel{
			Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "updated_at", Value: -1}},
			Options: options.Index().SetName("recent_user_updated"),
		}},
		{"reviews", mongo.IndexModel{
			Keys:    bson.D{{Key: "product_id", Value: 1}, {Key: "customer_id", Value: 1}},
			Options: options.Index().SetUnique(true).SetName("review_product_customer"),
		}},
		{"reviews", mongo.IndexModel{
			Keys:    bson.D{{Key: "product_id", Value: 1}, {Key: "created_at", Value: -1}},
			Options: options.Index().SetName("review_product_created"),
		}},
		{"coupons", mongo.IndexModel{
			Keys:    bson.D{{Key: "code", Value: 1}},
			Options: options.Index().SetUnique(true).SetName("coupon_code"),
		}},
		{"coupons", mongo.IndexModel{
			Keys:    bson.D{{Key: "active", Value: 1}, {Key: "ends_at", Value: 1}},
			Options: options.Index().SetName("coupon_active_expiry"),
		}},
		{"coupon_redemptions", mongo.IndexModel{
			Keys:    bson.D{{Key: "coupon_id", Value: 1}, {Key: "user_id", Value: 1}},
			Options: options.Index().SetUnique(true).SetName("coupon_once_per_user"),
		}},
		{"notifications", mongo.IndexModel{
			Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "read_at", Value: 1}, {Key: "created_at", Value: -1}},
			Options: options.Index().SetName("notification_inbox"),
		}},
		{"support_tickets", mongo.IndexModel{
			Keys:    bson.D{{Key: "customer_id", Value: 1}, {Key: "updated_at", Value: -1}},
			Options: options.Index().SetName("support_customer_updated"),
		}},
		{"support_tickets", mongo.IndexModel{
			Keys:    bson.D{{Key: "status", Value: 1}, {Key: "updated_at", Value: -1}},
			Options: options.Index().SetName("support_status_updated"),
		}},
		{"refund_requests", mongo.IndexModel{
			Keys:    bson.D{{Key: "order_id", Value: 1}},
			Options: options.Index().SetUnique(true).SetName("refund_order"),
		}},
		{"refund_requests", mongo.IndexModel{
			Keys:    bson.D{{Key: "customer_id", Value: 1}, {Key: "created_at", Value: -1}},
			Options: options.Index().SetName("refund_customer_created"),
		}},
		{"refund_requests", mongo.IndexModel{
			Keys:    bson.D{{Key: "status", Value: 1}, {Key: "created_at", Value: -1}},
			Options: options.Index().SetName("refund_status_created"),
		}},
	}
	for _, spec := range specs {
		if _, err := db.Collection(spec.collection).Indexes().CreateOne(ctx, spec.model); err != nil {
			return err
		}
	}
	return nil
}

func createSellerStorefrontIndexes(ctx context.Context, db *mongo.Database) error {
	specs := []struct {
		collection string
		model      mongo.IndexModel
	}{
		{"seller_profiles", mongo.IndexModel{
			Keys:    bson.D{{Key: "seller_id", Value: 1}},
			Options: options.Index().SetUnique(true).SetName("seller_profile_seller"),
		}},
		{"seller_profiles", mongo.IndexModel{
			Keys:    bson.D{{Key: "slug", Value: 1}},
			Options: options.Index().SetUnique(true).SetName("seller_profile_slug"),
		}},
		{"seller_profiles", mongo.IndexModel{
			Keys: bson.D{
				{Key: "shop_name", Value: "text"},
				{Key: "description", Value: "text"},
				{Key: "location", Value: "text"},
			},
			Options: options.Index().
				SetName("seller_profile_search").
				SetWeights(bson.M{"shop_name": 10, "location": 3, "description": 1}),
		}},
		{"seller_profiles", mongo.IndexModel{
			Keys: bson.D{
				{Key: "status", Value: 1},
				{Key: "follower_count", Value: -1},
				{Key: "_id", Value: -1},
			},
			Options: options.Index().SetName("seller_profile_popularity"),
		}},
		{"seller_follows", mongo.IndexModel{
			Keys: bson.D{
				{Key: "user_id", Value: 1},
				{Key: "seller_id", Value: 1},
			},
			Options: options.Index().SetUnique(true).SetName("seller_follow_user_seller"),
		}},
		{"seller_follows", mongo.IndexModel{
			Keys: bson.D{
				{Key: "user_id", Value: 1},
				{Key: "created_at", Value: -1},
			},
			Options: options.Index().SetName("seller_follow_user_created"),
		}},
		{"seller_follows", mongo.IndexModel{
			Keys: bson.D{
				{Key: "seller_id", Value: 1},
				{Key: "created_at", Value: -1},
			},
			Options: options.Index().SetName("seller_follow_seller_created"),
		}},
		{"products", mongo.IndexModel{
			Keys: bson.D{
				{Key: "seller_id", Value: 1},
				{Key: "created_at", Value: -1},
				{Key: "_id", Value: -1},
			},
			Options: options.Index().SetName("seller_storefront_products"),
		}},
	}
	for _, spec := range specs {
		if _, err := db.Collection(spec.collection).Indexes().CreateOne(ctx, spec.model); err != nil {
			return err
		}
	}

	cursor, err := db.Collection("users").Find(ctx, bson.M{"seller_status": "approved"})
	if err != nil {
		return err
	}
	defer cursor.Close(ctx)
	var sellers []model.User
	if err := cursor.All(ctx, &sellers); err != nil {
		return err
	}
	now := time.Now().UTC()
	for _, seller := range sellers {
		shopName := strings.TrimSpace(seller.ShopName)
		if shopName == "" {
			shopName = strings.TrimSpace(seller.Name + " " + seller.Lastname)
		}
		joinedAt := seller.CreatedAt.UTC()
		if joinedAt.IsZero() {
			joinedAt = now
		}
		_, err := db.Collection("seller_profiles").UpdateOne(
			ctx,
			bson.M{"seller_id": seller.ID},
			bson.M{
				"$set": bson.M{
					"shop_name":  shopName,
					"location":   strings.TrimSpace(seller.ShopLocation),
					"verified":   true,
					"updated_at": now,
				},
				"$setOnInsert": bson.M{
					"_id":            bson.NewObjectID(),
					"seller_id":      seller.ID,
					"slug":           model.SellerSlug(shopName, seller.ID),
					"logo_url":       strings.TrimSpace(seller.ProfileImage),
					"banner_url":     "",
					"description":    "",
					"status":         model.SellerProfileStatusActive,
					"preferred":      false,
					"follower_count": int64(0),
					"joined_at":      joinedAt,
					"created_at":     now,
				},
			},
			options.UpdateOne().SetUpsert(true),
		)
		if err != nil {
			return err
		}
	}
	return nil
}

func migrateCouponOwnershipAndReservations(
	ctx context.Context,
	db *mongo.Database,
) error {
	if _, err := db.Collection("coupons").UpdateMany(
		ctx,
		bson.M{},
		bson.M{"$set": bson.M{
			"owner_type":             model.CouponOwnerPlatform,
			"coupon_type":            model.CouponTypePlatform,
			"scope_type":             model.CouponScopeAll,
			"product_ids":            bson.A{},
			"funded_by":              model.CouponFundedByPlatform,
			"visibility":             model.CouponVisibilityPublic,
			"reserved_count":         int64(0),
			"per_user_limit":         int64(1),
			"budget_satang":          int64(0),
			"reserved_budget_satang": int64(0),
			"redeemed_budget_satang": int64(0),
		}},
	); err != nil {
		return err
	}
	if _, err := db.Collection("coupons").UpdateMany(
		ctx,
		bson.M{"status": bson.M{"$exists": false}},
		mongo.Pipeline{bson.D{{Key: "$set", Value: bson.M{
			"status": bson.M{"$cond": bson.A{
				"$active",
				model.CouponStatusActive,
				model.CouponStatusDraft,
			}},
		}}}},
	); err != nil {
		return err
	}
	if _, err := db.Collection("coupon_redemptions").UpdateMany(
		ctx,
		bson.M{"status": bson.M{"$exists": false}},
		mongo.Pipeline{bson.D{{Key: "$set", Value: bson.M{
			"status":      model.CouponUsageRedeemed,
			"reserved_at": "$created_at",
			"redeemed_at": "$created_at",
			"updated_at":  "$created_at",
		}}}},
	); err != nil {
		return err
	}

	if err := db.Collection("coupon_redemptions").
		Indexes().
		DropOne(ctx, "coupon_once_per_user"); err != nil &&
		!isMongoIndexNotFound(err) {
		return err
	}
	specs := []struct {
		collection string
		model      mongo.IndexModel
	}{
		{"coupon_redemptions", mongo.IndexModel{
			Keys: bson.D{
				{Key: "coupon_id", Value: 1},
				{Key: "user_id", Value: 1},
				{Key: "checkout_key", Value: 1},
			},
			Options: options.Index().
				SetUnique(true).
				SetName("coupon_usage_checkout"),
		}},
		{"coupon_redemptions", mongo.IndexModel{
			Keys: bson.D{
				{Key: "checkout_key", Value: 1},
				{Key: "status", Value: 1},
			},
			Options: options.Index().SetName("coupon_usage_checkout_status"),
		}},
		{"coupon_user_counters", mongo.IndexModel{
			Keys: bson.D{
				{Key: "coupon_id", Value: 1},
				{Key: "user_id", Value: 1},
			},
			Options: options.Index().
				SetUnique(true).
				SetName("coupon_user_counter"),
		}},
		{"coupons", mongo.IndexModel{
			Keys: bson.D{
				{Key: "owner_type", Value: 1},
				{Key: "owner_id", Value: 1},
				{Key: "created_at", Value: -1},
			},
			Options: options.Index().SetName("coupon_owner_created"),
		}},
		{"coupons", mongo.IndexModel{
			Keys: bson.D{
				{Key: "status", Value: 1},
				{Key: "starts_at", Value: 1},
				{Key: "ends_at", Value: 1},
			},
			Options: options.Index().SetName("coupon_status_window"),
		}},
	}
	for _, spec := range specs {
		if _, err := db.Collection(spec.collection).
			Indexes().
			CreateOne(ctx, spec.model); err != nil {
			return err
		}
	}

	cursor, err := db.Collection("coupon_redemptions").Aggregate(
		ctx,
		mongo.Pipeline{
			bson.D{{Key: "$match", Value: bson.M{
				"status": bson.M{"$in": bson.A{
					model.CouponUsageReserved,
					model.CouponUsageRedeemed,
				}},
			}}},
			bson.D{{Key: "$group", Value: bson.M{
				"_id": bson.M{
					"coupon_id": "$coupon_id",
					"user_id":   "$user_id",
				},
				"reserved_count": bson.M{"$sum": bson.M{"$cond": bson.A{
					bson.M{"$eq": bson.A{"$status", model.CouponUsageReserved}},
					1,
					0,
				}}},
				"used_count": bson.M{"$sum": bson.M{"$cond": bson.A{
					bson.M{"$eq": bson.A{"$status", model.CouponUsageRedeemed}},
					1,
					0,
				}}},
			}}},
		},
	)
	if err != nil {
		return err
	}
	defer cursor.Close(ctx)
	type couponCounterBackfill struct {
		ID struct {
			CouponID bson.ObjectID `bson:"coupon_id"`
			UserID   bson.ObjectID `bson:"user_id"`
		} `bson:"_id"`
		ReservedCount int64 `bson:"reserved_count"`
		UsedCount     int64 `bson:"used_count"`
	}
	var counters []couponCounterBackfill
	if err := cursor.All(ctx, &counters); err != nil {
		return err
	}
	now := time.Now().UTC()
	for _, counter := range counters {
		_, err := db.Collection("coupon_user_counters").UpdateOne(
			ctx,
			bson.M{
				"coupon_id": counter.ID.CouponID,
				"user_id":   counter.ID.UserID,
			},
			bson.M{
				"$set": bson.M{
					"reserved_count": counter.ReservedCount,
					"used_count":     counter.UsedCount,
					"updated_at":     now,
				},
				"$setOnInsert": bson.M{
					"_id":        bson.NewObjectID(),
					"created_at": now,
				},
			},
			options.UpdateOne().SetUpsert(true),
		)
		if err != nil {
			return err
		}
	}
	return nil
}

func migrateCouponStackingGroups(
	ctx context.Context,
	db *mongo.Database,
) error {
	_, err := db.Collection("coupons").UpdateMany(
		ctx,
		bson.M{"stacking_group": bson.M{"$exists": false}},
		mongo.Pipeline{bson.D{{Key: "$set", Value: bson.M{
			"stacking_group": bson.M{"$cond": bson.A{
				bson.M{"$eq": bson.A{
					"$owner_type",
					model.CouponOwnerSeller,
				}},
				model.CouponStackingGroupSeller,
				model.CouponStackingGroupPlatform,
			}},
			"updated_at": time.Now().UTC(),
		}}}},
	)
	return err
}

func isMongoIndexNotFound(err error) bool {
	var commandError mongo.CommandError
	return errors.As(err, &commandError) && commandError.Code == 27
}
