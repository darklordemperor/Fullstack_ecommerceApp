package push

import (
	"context"
	"log/slog"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// LogSender writes pushes to the log instead of sending them (development).
// Production rejects it: message text would end up in the logs.
type LogSender struct{}

var _ domain.PushSender = LogSender{}

func (LogSender) Send(_ context.Context, token string, message model.PushMessage) error {
	suffix := token
	if len(suffix) > 6 {
		suffix = suffix[len(suffix)-6:]
	}
	slog.Info("push (log provider)", "device", "…"+suffix, "type", message.Data["type"], "title", message.Title)
	return nil
}
