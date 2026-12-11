//go:build integration

package app_test

import (
	"fmt"
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// A customer's device registrations stay at the newest MaxPushTokensPerUser,
// the ones pushes go to.
func TestPushTokensArePrunedToTheNewest(t *testing.T) {
	server := newIntegrationServerWithConfig(t, fastPushLogConfig)
	user := registerCustomer(t, server, "push.prune@example.com")
	session := login(t, server, user.Email, testPassword)
	for i := range model.MaxPushTokensPerUser + 3 {
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/push-tokens", session.Token, "",
			map[string]any{"token": fmt.Sprintf("fid-prune-%02d", i), "platform": "android", "kind": "fid"}),
			http.StatusOK)
	}
	count, err := server.database.Collection("push_tokens").CountDocuments(t.Context(), bson.M{"user_id": session.User.ID})
	if err != nil || count != model.MaxPushTokensPerUser {
		t.Fatalf("stored tokens = %d, %v; want %d", count, err, model.MaxPushTokensPerUser)
	}
	oldest, err := server.database.Collection("push_tokens").CountDocuments(t.Context(),
		bson.M{"token": bson.M{"$in": bson.A{"fid-prune-00", "fid-prune-01", "fid-prune-02"}}})
	if err != nil || oldest != 0 {
		t.Fatalf("the three oldest registrations remain: %d, %v", oldest, err)
	}
}
