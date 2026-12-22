package observability

import (
	"errors"
	"fmt"
	"log/slog"
	"testing"
)

func TestMaskText(t *testing.T) {
	tests := map[string]struct{ text, want string }{
		"duplicate key": {
			`E11000 duplicate key error dup key: { email: "somchai.k@example.co.th" }`,
			`E11000 duplicate key error dup key: { email: "s***@example.co.th" }`,
		},
		"mail server refusal": {"550 5.1.1 <a@example.com>: unknown", "550 5.1.1 <a***@example.com>: unknown"},
		"database URI":        {"dial mongodb://shop:p4ss@db.internal:27017/x", "dial mongodb://[REDACTED]@db.internal:27017/x"},
		"redis URI":           {"dial redis://:p4ss@cache:6379", "dial redis://[REDACTED]@cache:6379"},
		"stripe key":          {"invalid key sk_live_abc123DEF456", "invalid key [REDACTED]"},
		"client secret":       {"intent pi_3Nabc_secret_xyz987", "intent pi_3Nabc[REDACTED]"},
		"bearer token":        {"header Bearer abc.def-ghi rejected", "header [REDACTED] rejected"},
		"web token":           {"bad eyJhbGciOiJI.eyJzdWIiOiIx.c2ln here", "bad [REDACTED] here"},
		"ordinary text":       {"refund_reconciliation failed for risk_score 3", "refund_reconciliation failed for risk_score 3"},
	}
	for name, tt := range tests {
		t.Run(name, func(t *testing.T) {
			if got := MaskText(tt.text); got != tt.want {
				t.Fatalf("got  %s\nwant %s", got, tt.want)
			}
		})
	}
}

func TestLogLinesAreMasked(t *testing.T) {
	cause := errors.New("550 <buyer@example.com>: unknown user")
	line := logLine(t, func(l *slog.Logger) {
		l.With("email", "buyer@example.com").Info("mail to buyer@example.com",
			"error", fmt.Errorf("SMTP RCPT TO: %w", cause),
			"password", "abc12345",
			"problems", []string{"smtp://user:pass@mail"},
			"to", Unmasked("dev@example.com"),
			slog.Group("request", "token", "abc"),
		)
	})
	for key, want := range map[string]string{
		"level":    "INFO",
		"msg":      "mail to b***@example.com",
		"email":    "b***@example.com",
		"error":    "SMTP RCPT TO: 550 <b***@example.com>: unknown user",
		"password": redacted,
		"problems": "[smtp://[REDACTED]@mail]",
		"to":       "dev@example.com",
		"request":  "map[token:[REDACTED]]",
	} {
		if got := fmt.Sprint(line[key]); got != want {
			t.Errorf("%s = %s, want %s", key, got, want)
		}
	}
}
