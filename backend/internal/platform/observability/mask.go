package observability

import (
	"log/slog"
	"regexp"
	"strings"
)

// Logs are kept for days and searched by more people than the database, so
// secrets and contact details are masked before a line is written, whichever
// call wrote it. Errors are the usual way in: MongoDB's duplicate-key error
// quotes the email, a mail server's refusal quotes the recipient.

const redacted = "[REDACTED]"

// secretKeys are attribute names whose value never belongs in a log.
var secretKeys = map[string]bool{
	"password": true, "secret": true, "client_secret": true, "authorization": true,
	"token": true, "access_token": true, "refresh_token": true, "api_key": true,
	"phone": true, "address": true,
}

var (
	urlCredentials = regexp.MustCompile(`://[^/\s@]+@`)
	emailAddress   = regexp.MustCompile(`([A-Za-z0-9_])[A-Za-z0-9._%+\-]*@([A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)+)`)
	providerKey    = regexp.MustCompile(`\b(?:sk|rk|pk|whsec)_[A-Za-z0-9_]{8,}|_secret_[A-Za-z0-9]+`)
	jsonWebToken   = regexp.MustCompile(`eyJ[\w\-]+\.[\w\-]+\.[\w\-]*`)
	bearerToken    = regexp.MustCompile(`(?i)\bbearer\s+[^\s"]+`)
)

// Unmasked is text logged as it is. Only the development email provider
// needs it: showing the address and the code is its purpose, and production
// rejects it.
type Unmasked string

// MaskText hides credentials and shortens email addresses (t***@example.com)
// in free text such as an error message.
func MaskText(text string) string {
	if strings.Contains(text, "@") {
		text = urlCredentials.ReplaceAllString(text, "://"+redacted+"@")
		text = emailAddress.ReplaceAllString(text, "$1***@$2")
	}
	if strings.Contains(text, "_") {
		text = providerKey.ReplaceAllString(text, redacted)
	}
	if strings.Contains(text, "eyJ") {
		text = jsonWebToken.ReplaceAllString(text, redacted)
	}
	if strings.Contains(text, "earer ") || strings.Contains(text, "EARER ") {
		text = bearerToken.ReplaceAllString(text, redacted)
	}
	return text
}

// maskAttr is the JSON handler's ReplaceAttr: it sees every attribute and
// the message. Structs are not inspected; log their fields instead.
func maskAttr(_ []string, attr slog.Attr) slog.Attr {
	if secretKeys[attr.Key] {
		return slog.String(attr.Key, redacted)
	}
	switch attr.Value.Kind() {
	case slog.KindString:
		attr.Value = slog.StringValue(MaskText(attr.Value.String()))
	case slog.KindAny:
		switch value := attr.Value.Any().(type) {
		case Unmasked:
			attr.Value = slog.StringValue(string(value))
		case error:
			attr.Value = slog.StringValue(MaskText(value.Error()))
		case []string:
			masked := make([]string, len(value))
			for i, text := range value {
				masked[i] = MaskText(text)
			}
			attr.Value = slog.AnyValue(masked)
		}
	}
	return attr
}
