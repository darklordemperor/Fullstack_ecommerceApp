//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestProductQuestionsFlowFromAskToAnswerAndModeration(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	const email = "question.asker@example.com"
	askerUser := registerCustomer(t, server, email)
	asker := login(t, server, email, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Question Lamp", 900))
	questionsPath := "/api/v1/products/" + product.ID.Hex() + "/questions"

	requireError(t, server.request(t, http.MethodPost, questionsPath, "", "", map[string]any{"question": "Is it dimmable?"}),
		http.StatusUnauthorized, "unauthorized")
	requireError(t, server.request(t, http.MethodPost, questionsPath, asker.Token, "", map[string]any{"question": "Dim?"}),
		http.StatusBadRequest, "invalid_question")
	requireError(t, server.request(t, http.MethodPost, questionsPath, seller.Token, "", map[string]any{"question": "Is my own lamp good?"}),
		http.StatusForbidden, "own_product_question")

	asked := server.request(t, http.MethodPost, questionsPath, asker.Token, "", map[string]any{"question": "Is the lamp dimmable?"})
	requireSuccess(t, asked, http.StatusCreated)
	var question model.ProductQuestion
	decodeJSON(t, asked.Data, &question)
	for i := 0; i < model.MaxOpenQuestionsPerProduct-1; i++ {
		requireSuccess(t, server.request(t, http.MethodPost, questionsPath, asker.Token, "",
			map[string]any{"question": "Another question about it?"}), http.StatusCreated)
	}
	requireError(t, server.request(t, http.MethodPost, questionsPath, asker.Token, "",
		map[string]any{"question": "One question too many?"}), http.StatusConflict, "too_many_open_questions")

	// The seller sees it in the unanswered inbox and answers it.
	inbox := server.request(t, http.MethodGet, "/api/v1/seller/questions?status=unanswered", seller.Token, "", nil)
	requireSuccess(t, inbox, http.StatusOK)
	var open []model.ProductQuestionView
	decodeJSON(t, inbox.Data, &open)
	if len(open) != model.MaxOpenQuestionsPerProduct || open[0].ProductName != "Question Lamp" {
		t.Fatalf("seller inbox = %+v", open)
	}
	answerPath := "/api/v1/seller/questions/" + question.ID.Hex() + "/answer"
	requireSuccess(t, server.request(t, http.MethodPut, answerPath, seller.Token, "",
		map[string]any{"answer": "Yes, with any standard dimmer."}), http.StatusOK)
	if got := countNotifications(t, server, asker.Token, model.NotificationTypeQuestionAnswered); got != 1 {
		t.Fatalf("asker answered notifications = %d", got)
	}
	if got := countNotifications(t, server, seller.Token, model.NotificationTypeProductQuestion); got != model.MaxOpenQuestionsPerProduct {
		t.Fatalf("seller question notifications = %d", got)
	}

	public := server.request(t, http.MethodGet, questionsPath, "", "", nil)
	requireSuccess(t, public, http.StatusOK)
	var listed []model.ProductQuestion
	decodeJSON(t, public.Data, &listed)
	answered := 0
	for _, item := range listed {
		if item.ID == question.ID && item.Answer == "Yes, with any standard dimmer." && item.CustomerName == "Other Customer" {
			answered++
		}
	}
	if len(listed) != model.MaxOpenQuestionsPerProduct || answered != 1 {
		t.Fatalf("public questions = %+v", listed)
	}

	// Export lists them; account deletion keeps them as "Deleted user".
	exported := server.request(t, http.MethodGet, "/api/v1/users/me/export", asker.Token, "", nil)
	requireSuccess(t, exported, http.StatusOK)
	var export model.PersonalDataExport
	decodeJSON(t, exported.Data, &export)
	if export.FormatVersion != model.DataExportFormatVersion || len(export.ProductQuestions) != model.MaxOpenQuestionsPerProduct {
		t.Fatalf("export questions = %d (format %d)", len(export.ProductQuestions), export.FormatVersion)
	}

	// Admin removes one; the removal is audited.
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/admin/questions/"+question.ID.Hex(), admin.Token, "", nil), http.StatusOK)
	audit, err := server.database.Collection("admin_audit_logs").CountDocuments(t.Context(),
		bson.M{"action": "product_question.deleted", "target_id": question.ID})
	if err != nil || audit != 1 {
		t.Fatalf("question deletion audit entries = %d, %v", audit, err)
	}
	adminList := server.request(t, http.MethodGet, "/api/v1/admin/questions?search=another", admin.Token, "", nil)
	requireSuccess(t, adminList, http.StatusOK)
	var moderated []model.ProductQuestionView
	decodeJSON(t, adminList.Data, &moderated)
	if len(moderated) != model.MaxOpenQuestionsPerProduct-1 {
		t.Fatalf("admin search = %+v", moderated)
	}

	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/users/me", asker.Token, "",
		map[string]any{"password": testPassword}), http.StatusOK)
	kept, err := server.database.Collection("product_questions").CountDocuments(t.Context(),
		bson.M{"customer_id": askerUser.ID, "customer_name": "Deleted user"})
	if err != nil || kept != model.MaxOpenQuestionsPerProduct-1 {
		t.Fatalf("anonymized questions after deletion = %d, %v", kept, err)
	}
}
