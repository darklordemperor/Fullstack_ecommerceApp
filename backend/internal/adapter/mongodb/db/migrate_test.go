package db

import (
	"testing"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

func TestPendingMigrationsSelectsUnappliedInOrder(t *testing.T) {
	all := []Migration{{Version: 1}, {Version: 2}, {Version: 3}}
	pending := pendingMigrations(map[int]bool{1: true}, all)
	if len(pending) != 2 || pending[0].Version != 2 || pending[1].Version != 3 {
		t.Fatalf("expected versions [2,3], got %+v", pending)
	}
}

func TestPendingMigrationsSortsByVersion(t *testing.T) {
	all := []Migration{{Version: 3}, {Version: 1}, {Version: 2}}
	pending := pendingMigrations(map[int]bool{}, all)
	for i, want := range []int{1, 2, 3} {
		if pending[i].Version != want {
			t.Fatalf("expected ascending versions, got %+v", pending)
		}
	}
}

func TestPendingMigrationsEmptyWhenAllApplied(t *testing.T) {
	all := []Migration{{Version: 1}, {Version: 2}}
	if pending := pendingMigrations(map[int]bool{1: true, 2: true}, all); len(pending) != 0 {
		t.Fatalf("expected no pending migrations, got %+v", pending)
	}
}

func TestRegisteredMigrationsAreUniqueAndOrdered(t *testing.T) {
	seen := map[int]bool{}
	last := 0
	for _, m := range migrations {
		if seen[m.Version] {
			t.Fatalf("duplicate migration version %d", m.Version)
		}
		if m.Version <= last {
			t.Fatalf("migrations must be strictly ascending; %d after %d", m.Version, last)
		}
		if m.Up == nil {
			t.Fatalf("migration %d has no Up function", m.Version)
		}
		seen[m.Version] = true
		last = m.Version
	}
}

func TestQueryScaleReadinessIndexesCoverHotQueryShapes(t *testing.T) {
	want := map[string]bson.D{
		"products": {
			{Key: "seller_id", Value: 1},
			{Key: "updated_at", Value: -1},
			{Key: "_id", Value: -1},
		},
		"notifications": {
			{Key: "user_id", Value: 1},
			{Key: "created_at", Value: -1},
			{Key: "_id", Value: -1},
		},
		"support_tickets": {
			{Key: "updated_at", Value: -1},
			{Key: "_id", Value: -1},
		},
		"refund_requests": {
			{Key: "created_at", Value: -1},
			{Key: "_id", Value: -1},
		},
	}
	for _, spec := range queryScaleReadinessIndexes() {
		keys, ok := spec.model.Keys.(bson.D)
		if !ok {
			t.Fatalf("%s index keys are %T, want bson.D", spec.collection, spec.model.Keys)
		}
		if expected, exists := want[spec.collection]; exists && equalIndexKeys(keys, expected) {
			delete(want, spec.collection)
		}
	}
	if len(want) != 0 {
		t.Fatalf("missing hot-query index shapes: %#v", want)
	}
}

func TestQueryScaleReadinessValidatorsStartNonBlocking(t *testing.T) {
	validators := queryScaleReadinessValidators()
	if len(validators) != 4 {
		t.Fatalf("expected four core validators, got %d", len(validators))
	}
	for _, validator := range validators {
		if validator.schema["bsonType"] != "object" {
			t.Fatalf("%s validator must require object documents", validator.collection)
		}
		if _, ok := validator.schema["required"].(bson.A); !ok {
			t.Fatalf("%s validator has no required field list", validator.collection)
		}
	}
}

func TestStockReservationIndexesCoverLifecycleQueriesAndRetention(t *testing.T) {
	want := map[string]bson.D{
		"stock_reservation_checkout_line": {
			{Key: "checkout_id", Value: 1},
			{Key: "product_id", Value: 1},
			{Key: "variant_id", Value: 1},
		},
		"stock_reservation_expiry": {
			{Key: "status", Value: 1},
			{Key: "expires_at", Value: 1},
			{Key: "checkout_id", Value: 1},
		},
		"stock_reservation_checkout_status": {
			{Key: "checkout_id", Value: 1},
			{Key: "status", Value: 1},
		},
		"stock_reservation_purge": {
			{Key: "purge_at", Value: 1},
		},
		"payment_webhook_event_purge": {
			{Key: "purge_at", Value: 1},
		},
		"payment_webhook_reference_received": {
			{Key: "reference", Value: 1},
			{Key: "received_at", Value: -1},
		},
	}

	for _, spec := range stockReservationIndexes() {
		resolved := options.IndexOptions{}
		for _, apply := range spec.model.Options.List() {
			if err := apply(&resolved); err != nil {
				t.Fatalf("resolve %s index options: %v", spec.collection, err)
			}
		}
		if resolved.Name == nil {
			t.Fatalf("%s index has no stable name", spec.collection)
		}
		expected, ok := want[*resolved.Name]
		if !ok {
			t.Fatalf("unexpected index %q", *resolved.Name)
		}
		keys, ok := spec.model.Keys.(bson.D)
		if !ok || !equalIndexKeys(keys, expected) {
			t.Errorf("%s keys = %#v, want %#v", *resolved.Name, keys, expected)
		}
		if *resolved.Name == "stock_reservation_checkout_line" &&
			(resolved.Unique == nil || !*resolved.Unique) {
			t.Error("checkout line index must be unique")
		}
		if *resolved.Name == "stock_reservation_purge" ||
			*resolved.Name == "payment_webhook_event_purge" {
			if resolved.ExpireAfterSeconds == nil || *resolved.ExpireAfterSeconds != 0 {
				t.Errorf("%s must be an immediate TTL index", *resolved.Name)
			}
		}
		delete(want, *resolved.Name)
	}
	if len(want) != 0 {
		t.Fatalf("missing reservation indexes: %#v", want)
	}
}

func TestStockReservationValidatorsAreStrictReady(t *testing.T) {
	validators := stockReservationValidators()
	if len(validators) != 2 {
		t.Fatalf("validator count = %d, want 2", len(validators))
	}
	for _, validator := range validators {
		if validator.schema["bsonType"] != "object" {
			t.Fatalf("%s validator must require object documents", validator.collection)
		}
		required, ok := validator.schema["required"].(bson.A)
		if !ok || len(required) == 0 {
			t.Fatalf("%s validator has no required field list", validator.collection)
		}
	}
}

func TestInventoryVisibilityIndexesCoverOwnedReadsAndIdempotency(t *testing.T) {
	want := map[string]bson.D{
		"checkout_customer_order": {
			{Key: "user_id", Value: 1},
			{Key: "order_ids", Value: 1},
		},
		"inventory_movement_seller_created": {
			{Key: "seller_id", Value: 1},
			{Key: "created_at", Value: -1},
			{Key: "_id", Value: -1},
		},
		"inventory_movement_reservation_type": {
			{Key: "reservation_id", Value: 1},
			{Key: "type", Value: 1},
		},
	}
	for _, spec := range inventoryVisibilityIndexes() {
		resolved := options.IndexOptions{}
		for _, apply := range spec.model.Options.List() {
			if err := apply(&resolved); err != nil {
				t.Fatalf("resolve %s index options: %v", spec.collection, err)
			}
		}
		if resolved.Name == nil {
			t.Fatalf("%s index has no name", spec.collection)
		}
		keys, ok := spec.model.Keys.(bson.D)
		if !ok || !equalIndexKeys(keys, want[*resolved.Name]) {
			t.Errorf("%s keys = %#v, want %#v", *resolved.Name, keys, want[*resolved.Name])
		}
		if *resolved.Name == "inventory_movement_reservation_type" &&
			(resolved.Unique == nil || !*resolved.Unique) {
			t.Error("reservation movement identity must be unique")
		}
		delete(want, *resolved.Name)
	}
	if len(want) != 0 {
		t.Fatalf("missing inventory visibility indexes: %#v", want)
	}
}

func TestProviderRefundIndexesCoverIdempotencyAndRecovery(t *testing.T) {
	want := map[string]bson.D{
		"refund_provider_reference": {
			{Key: "payment_provider", Value: 1},
			{Key: "provider_refund_id", Value: 1},
		},
		"refund_status_updated": {
			{Key: "status", Value: 1},
			{Key: "updated_at", Value: 1},
			{Key: "_id", Value: 1},
		},
		"provider_event_kind_reference": {
			{Key: "kind", Value: 1},
			{Key: "reference", Value: 1},
			{Key: "received_at", Value: -1},
		},
	}

	for _, spec := range providerRefundIndexes() {
		resolved := options.IndexOptions{}
		for _, apply := range spec.model.Options.List() {
			if err := apply(&resolved); err != nil {
				t.Fatalf("resolve %s index options: %v", spec.collection, err)
			}
		}
		if resolved.Name == nil {
			t.Fatalf("%s provider refund index has no stable name", spec.collection)
		}
		name := *resolved.Name
		keys, ok := spec.model.Keys.(bson.D)
		if !ok || !equalIndexKeys(keys, want[name]) {
			t.Errorf("%s keys = %#v, want %#v", name, keys, want[name])
		}
		if name == "refund_provider_reference" {
			if resolved.Unique == nil || !*resolved.Unique {
				t.Error("provider refund identity must be unique")
			}
			if resolved.PartialFilterExpression == nil {
				t.Error("provider refund identity must exclude requests without a provider reference")
			}
		}
		delete(want, name)
	}
	if len(want) != 0 {
		t.Fatalf("missing provider refund indexes: %#v", want)
	}
}

func TestRefundReconciliationIndexCoversLeaseClaim(t *testing.T) {
	specs := refundReconciliationIndexes()
	if len(specs) != 1 {
		t.Fatalf("expected one reconciliation claim index, got %d", len(specs))
	}
	want := bson.D{
		{Key: "status", Value: 1},
		{Key: "next_reconcile_at", Value: 1},
		{Key: "reconcile_lease_until", Value: 1},
		{Key: "_id", Value: 1},
	}
	keys, ok := specs[0].model.Keys.(bson.D)
	if !ok || !equalIndexKeys(keys, want) {
		t.Fatalf("claim index keys = %#v, want %#v", keys, want)
	}
	resolved := options.IndexOptions{}
	for _, apply := range specs[0].model.Options.List() {
		if err := apply(&resolved); err != nil {
			t.Fatalf("resolve claim index options: %v", err)
		}
	}
	if resolved.Name == nil || *resolved.Name != "refund_reconciliation_claim" {
		t.Fatalf("claim index name = %v", resolved.Name)
	}
	if resolved.PartialFilterExpression == nil {
		t.Fatal("claim index must exclude terminal and unsubmitted refunds")
	}
}

func TestOptimizedRefundReconciliationIndexSupportsClaimSort(t *testing.T) {
	specs := optimizedRefundReconciliationIndexes()
	if len(specs) != 1 {
		t.Fatalf("expected one optimized claim index, got %d", len(specs))
	}
	want := bson.D{
		{Key: "status", Value: 1},
		{Key: "next_reconcile_at", Value: 1},
		{Key: "_id", Value: 1},
		{Key: "reconcile_lease_until", Value: 1},
	}
	keys, ok := specs[0].model.Keys.(bson.D)
	if !ok || !equalIndexKeys(keys, want) {
		t.Fatalf("optimized claim index keys = %#v, want %#v", keys, want)
	}
	resolved := options.IndexOptions{}
	for _, apply := range specs[0].model.Options.List() {
		if err := apply(&resolved); err != nil {
			t.Fatalf("resolve optimized claim index options: %v", err)
		}
	}
	if resolved.Name == nil || *resolved.Name != "refund_reconciliation_claim_v2" {
		t.Fatalf("optimized claim index name = %v", resolved.Name)
	}
	if resolved.PartialFilterExpression == nil {
		t.Fatal("optimized claim index must remain partial")
	}
}

func TestProviderRefundSchemasRequireDurableIdentity(t *testing.T) {
	eventSchema := providerWebhookEventSchema()
	eventRequired, ok := eventSchema["required"].(bson.A)
	if !ok || !containsBSONValue(eventRequired, "kind") ||
		!containsBSONValue(eventRequired, "reference") {
		t.Fatalf("provider event schema lacks durable identity: %#v", eventRequired)
	}
	eventProperties, ok := eventSchema["properties"].(bson.M)
	if !ok {
		t.Fatal("provider event schema has no properties")
	}
	kind, ok := eventProperties["kind"].(bson.M)
	if !ok || !containsBSONValue(kind["enum"].(bson.A), "refund") {
		t.Fatalf("provider event schema does not accept refunds: %#v", kind)
	}

	refundSchema := refundRequestSchema()
	refundRequired, ok := refundSchema["required"].(bson.A)
	if !ok {
		t.Fatal("refund schema has no required fields")
	}
	for _, field := range []string{
		"amount_satang", "currency", "payment_provider", "payment_reference",
	} {
		if !containsBSONValue(refundRequired, field) {
			t.Errorf("refund schema does not require %s", field)
		}
	}
}

func containsBSONValue(values bson.A, wanted string) bool {
	for _, value := range values {
		if value == wanted {
			return true
		}
	}
	return false
}

func equalIndexKeys(left, right bson.D) bool {
	if len(left) != len(right) {
		return false
	}
	for i := range left {
		if left[i].Key != right[i].Key || left[i].Value != right[i].Value {
			return false
		}
	}
	return true
}
