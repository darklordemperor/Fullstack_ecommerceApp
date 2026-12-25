package usecase

import (
	"context"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type SupportUsecase struct {
	tickets       domain.SupportRepository
	notifications domain.NotificationRepository
}

func NewSupportUsecase(
	tickets domain.SupportRepository,
	notifications domain.NotificationRepository,
) *SupportUsecase {
	return &SupportUsecase{tickets: tickets, notifications: notifications}
}

func (u *SupportUsecase) Create(
	ctx context.Context,
	customerID model.ID,
	req model.CreateSupportTicketRequest,
) (*model.SupportTicket, error) {
	req.Subject = strings.TrimSpace(req.Subject)
	req.Category = strings.TrimSpace(req.Category)
	req.Message = strings.TrimSpace(req.Message)
	if len(req.Subject) < 5 || len(req.Subject) > 160 ||
		len(req.Message) < 10 || len(req.Message) > 4_000 ||
		!allowedSupportCategory(req.Category) {
		return nil, domain.ErrInvalidTicketStatus
	}
	now := time.Now().UTC()
	ticket := &model.SupportTicket{
		CustomerID: customerID, Subject: req.Subject, Category: req.Category,
		Status: model.TicketStatusOpen, Priority: "normal",
		Messages: []model.SupportMessage{{
			ID: model.NewID(), AuthorID: customerID,
			AuthorRole: "customer", Body: req.Message, CreatedAt: now,
		}},
	}
	if err := u.tickets.Create(ctx, ticket); err != nil {
		return nil, err
	}
	return ticket, nil
}

func allowedSupportCategory(category string) bool {
	switch category {
	case "order", "payment", "product", "account", "other":
		return true
	default:
		return false
	}
}

func (u *SupportUsecase) CustomerTickets(
	ctx context.Context,
	customerID model.ID,
	page model.PageRequest,
) ([]model.SupportTicket, model.PageMeta, error) {
	return u.tickets.PageByCustomer(ctx, customerID, page)
}

func (u *SupportUsecase) CustomerReply(
	ctx context.Context,
	customerID, ticketID model.ID,
	body string,
) error {
	ticket, err := u.tickets.FindByID(ctx, ticketID)
	if err != nil {
		return err
	}
	if ticket == nil {
		return domain.ErrNotFound
	}
	if ticket.CustomerID != customerID {
		return domain.ErrForbidden
	}
	return u.addMessage(ctx, ticketID, customerID, "customer", body)
}

func (u *SupportUsecase) AdminTickets(
	ctx context.Context,
	status string,
	page, limit int,
) ([]model.SupportTicket, model.PageMeta, error) {
	return u.tickets.FindAll(ctx, strings.TrimSpace(status), page, limit)
}

func (u *SupportUsecase) AdminReply(
	ctx context.Context,
	adminID, ticketID model.ID,
	body string,
) error {
	ticket, err := u.tickets.FindByID(ctx, ticketID)
	if err != nil {
		return err
	}
	if ticket == nil {
		return domain.ErrNotFound
	}
	if err := u.addMessage(ctx, ticketID, adminID, "admin", body); err != nil {
		return err
	}
	return u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: ticket.CustomerID, Type: model.NotificationTypeSupport,
		Title: "Support replied", Body: "A support agent replied to your ticket.",
		Data: map[string]string{"ticket_id": ticket.ID.Hex()},
	}})
}

func (u *SupportUsecase) addMessage(
	ctx context.Context,
	ticketID, authorID model.ID,
	role, body string,
) error {
	body = strings.TrimSpace(body)
	if len(body) < 1 || len(body) > 4_000 {
		return domain.ErrInvalidTicketStatus
	}
	updated, err := u.tickets.AddMessage(ctx, ticketID, model.SupportMessage{
		ID: model.NewID(), AuthorID: authorID, AuthorRole: role,
		Body: body, CreatedAt: time.Now().UTC(),
	})
	if err != nil {
		return err
	}
	if !updated {
		return domain.ErrInvalidTicketStatus
	}
	return nil
}

func (u *SupportUsecase) UpdateStatus(
	ctx context.Context,
	ticketID model.ID,
	req model.SupportStatusRequest,
) error {
	if !allowedTicketStatus(req.Status) ||
		(req.Priority != "low" && req.Priority != "normal" && req.Priority != "high" && req.Priority != "urgent") {
		return domain.ErrInvalidTicketStatus
	}
	ticket, err := u.tickets.FindByID(ctx, ticketID)
	if err != nil {
		return err
	}
	if ticket == nil {
		return domain.ErrNotFound
	}
	updated, err := u.tickets.UpdateStatus(ctx, ticketID, req.Status, req.Priority)
	if err != nil {
		return err
	}
	if !updated {
		return domain.ErrNotFound
	}
	return u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: ticket.CustomerID, Type: model.NotificationTypeSupport,
		Title: "Support ticket updated", Body: "Your support ticket status changed to " + req.Status + ".",
		Data: map[string]string{"ticket_id": ticket.ID.Hex(), "status": req.Status},
	}})
}

func allowedTicketStatus(status string) bool {
	switch status {
	case model.TicketStatusOpen, model.TicketStatusInProgress,
		model.TicketStatusResolved, model.TicketStatusClosed:
		return true
	default:
		return false
	}
}
