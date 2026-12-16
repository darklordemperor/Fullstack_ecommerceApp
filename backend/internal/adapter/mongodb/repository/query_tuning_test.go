package repository

import (
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestIsEmptyFilterOnlyForNoConditions(t *testing.T) {
	for _, filter := range []any{nil, bson.M{}, bson.D{}} {
		if !isEmptyFilter(filter) {
			t.Errorf("%#v should count as empty", filter)
		}
	}
	for _, filter := range []any{bson.M{"seller_id": 1}, bson.D{{Key: "status", Value: "paid"}}, []any{}} {
		if isEmptyFilter(filter) {
			t.Errorf("%#v must be counted, not estimated", filter)
		}
	}
}

func TestTimedMatchRepeatsCommonConditionsInEachBranch(t *testing.T) {
	window := model.SalesWindow{From: time.Unix(0, 0), To: time.Unix(100, 0)}
	match := timedMatch(bson.M{"status": "cancelled"}, "cancelled_at", "updated_at", window)
	if len(match) != 1 {
		t.Fatalf("only $or belongs at the top level (the planner plans each branch alone): %v", match)
	}
	branches, ok := match["$or"].(bson.A)
	if !ok || len(branches) != 2 {
		t.Fatalf("want two $or branches, got %v", match["$or"])
	}
	current, legacy := branches[0].(bson.M), branches[1].(bson.M)
	if current["status"] != "cancelled" || current["cancelled_at"] == nil {
		t.Errorf("current branch: %v", current)
	}
	if legacy["status"] != "cancelled" || legacy["updated_at"] == nil {
		t.Errorf("legacy branch: %v", legacy)
	}
	if value, present := legacy["cancelled_at"]; !present || value != nil {
		t.Errorf("legacy branch must require a missing cancelled_at: %v", legacy)
	}
}
