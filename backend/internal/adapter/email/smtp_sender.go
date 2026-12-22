package email

import (
	"bytes"
	"context"
	"crypto/rand"
	"crypto/tls"
	"encoding/hex"
	"errors"
	"fmt"
	"mime"
	"mime/quotedprintable"
	"net"
	"net/mail"
	"net/smtp"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/observability"
)

var _ domain.EmailSender = (*SMTPSender)(nil)

// defaultSMTPTimeout bounds one delivery when the context has no deadline.
const defaultSMTPTimeout = 15 * time.Second

// SMTPSender delivers plain-text UTF-8 mail through an SMTP submission
// server. It upgrades with STARTTLS whenever the server offers it, and
// net/smtp refuses to send credentials over an unencrypted connection to a
// non-local host. Implicit-TLS port 465 is not supported; use 587.
type SMTPSender struct {
	Host     string
	Port     int
	Username string
	Password string
	From     string
}

var errHeaderInjection = errors.New("email header contains a line break")

func (s *SMTPSender) Send(ctx context.Context, message model.EmailMessage) error {
	if _, err := mail.ParseAddress(message.To); err != nil {
		return fmt.Errorf("invalid recipient: %w", err)
	}
	payload, err := buildMessage(s.From, message, time.Now())
	if err != nil {
		return err
	}

	if _, hasDeadline := ctx.Deadline(); !hasDeadline {
		var cancel context.CancelFunc
		ctx, cancel = context.WithTimeout(ctx, defaultSMTPTimeout)
		defer cancel()
	}
	return smtpProvider.Call(ctx, "send", func(ctx context.Context) error {
		return s.deliver(ctx, message.To, payload)
	})
}

var smtpProvider = observability.Provider{Name: "smtp", IsFailure: func(err error) bool {
	return !errors.Is(err, context.Canceled)
}}

// deliver hands one message to the mail server.
func (s *SMTPSender) deliver(ctx context.Context, to string, payload []byte) error {
	address := net.JoinHostPort(s.Host, fmt.Sprint(s.Port))
	conn, err := (&net.Dialer{}).DialContext(ctx, "tcp", address)
	if err != nil {
		return fmt.Errorf("dial SMTP server: %w", err)
	}
	if deadline, ok := ctx.Deadline(); ok {
		_ = conn.SetDeadline(deadline)
	}
	client, err := smtp.NewClient(conn, s.Host)
	if err != nil {
		_ = conn.Close()
		return fmt.Errorf("start SMTP session: %w", err)
	}
	defer client.Close()

	if ok, _ := client.Extension("STARTTLS"); ok {
		if err := client.StartTLS(&tls.Config{ServerName: s.Host, MinVersion: tls.VersionTLS12}); err != nil {
			return fmt.Errorf("SMTP STARTTLS: %w", err)
		}
	}
	if s.Username != "" {
		if err := client.Auth(smtp.PlainAuth("", s.Username, s.Password, s.Host)); err != nil {
			return fmt.Errorf("SMTP auth: %w", err)
		}
	}
	from, err := mail.ParseAddress(s.From)
	if err != nil {
		return fmt.Errorf("invalid sender: %w", err)
	}
	if err := client.Mail(from.Address); err != nil {
		return fmt.Errorf("SMTP MAIL FROM: %w", err)
	}
	if err := client.Rcpt(to); err != nil {
		return fmt.Errorf("SMTP RCPT TO: %w", err)
	}
	writer, err := client.Data()
	if err != nil {
		return fmt.Errorf("SMTP DATA: %w", err)
	}
	if _, err := writer.Write(payload); err != nil {
		return fmt.Errorf("write SMTP message: %w", err)
	}
	if err := writer.Close(); err != nil {
		return fmt.Errorf("finish SMTP message: %w", err)
	}
	return client.Quit()
}

// buildMessage renders RFC 5322 headers (UTF-8 subject encoded per RFC 2047)
// and a quoted-printable body. CR/LF in header values is rejected.
func buildMessage(from string, message model.EmailMessage, now time.Time) ([]byte, error) {
	for _, value := range []string{from, message.To, message.Subject} {
		if strings.ContainsAny(value, "\r\n") {
			return nil, errHeaderInjection
		}
	}
	messageID := make([]byte, 12)
	if _, err := rand.Read(messageID); err != nil {
		return nil, err
	}
	domainPart := "localhost"
	if parsed, err := mail.ParseAddress(from); err == nil {
		if at := strings.LastIndex(parsed.Address, "@"); at >= 0 {
			domainPart = parsed.Address[at+1:]
		}
	}

	var buffer bytes.Buffer
	header := func(name, value string) { fmt.Fprintf(&buffer, "%s: %s\r\n", name, value) }
	header("From", from)
	header("To", message.To)
	header("Subject", mime.QEncoding.Encode("utf-8", message.Subject))
	header("Date", now.UTC().Format(time.RFC1123Z))
	header("Message-ID", fmt.Sprintf("<%s@%s>", hex.EncodeToString(messageID), domainPart))
	header("MIME-Version", "1.0")
	header("Content-Type", `text/plain; charset="utf-8"`)
	header("Content-Transfer-Encoding", "quoted-printable")
	buffer.WriteString("\r\n")
	body := quotedprintable.NewWriter(&buffer)
	text := strings.ReplaceAll(strings.ReplaceAll(message.Text, "\r\n", "\n"), "\n", "\r\n")
	if _, err := body.Write([]byte(text)); err != nil {
		return nil, err
	}
	if err := body.Close(); err != nil {
		return nil, err
	}
	return buffer.Bytes(), nil
}
