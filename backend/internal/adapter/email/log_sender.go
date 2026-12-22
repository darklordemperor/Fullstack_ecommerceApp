// Package email holds EmailSender adapters: a development logger and SMTP.
package email

import (
	"context"
	"log/slog"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/observability"
)

var _ domain.EmailSender = LogSender{}

// LogSender writes messages to the structured log instead of sending them.
// It exists for local development and disposable E2E fixtures, where codes
// are read from the API log. Production configuration rejects it because the
// log would then contain live account codes.
type LogSender struct{}

func (LogSender) Send(ctx context.Context, message model.EmailMessage) error {
	slog.InfoContext(
		ctx,
		"email not sent: development log provider",
		"to", observability.Unmasked(message.To),
		"subject", message.Subject,
		"body", observability.Unmasked(message.Text),
	)
	return nil
}
