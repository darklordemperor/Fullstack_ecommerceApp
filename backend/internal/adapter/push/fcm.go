// Package push delivers notifications to devices: FCM HTTP v1 in
// production, a log line in development.
package push

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"time"

	"ecommerce/backend/internal/adapter/resilience"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/metrics"
	"ecommerce/backend/internal/platform/observability"
	"golang.org/x/oauth2"
	"golang.org/x/oauth2/google"
)

const fcmScope = "https://www.googleapis.com/auth/firebase.messaging"

// FCMSender sends through Firebase Cloud Messaging's HTTP v1 API, signed in
// with a service account (OAuth 2 JWT bearer, tokens cached and refreshed).
type FCMSender struct {
	client   *http.Client
	endpoint string
	breaker  *resilience.Breaker
}

// One FCM call is bounded, and after fcmBreakerThreshold consecutive
// failures (no answer, 5xx, 429) sends are refused for fcmOpenFor: the push
// worker leaves the notifications pending and retries later.
const (
	fcmTimeout          = 10 * time.Second
	fcmBreakerThreshold = 5
	fcmOpenFor          = 30 * time.Second
)

var _ domain.PushSender = (*FCMSender)(nil)

// FCMOption adjusts an FCMSender; tests point it at a fake server.
type FCMOption func(*FCMSender)

// WithFCMBaseURL replaces https://fcm.googleapis.com.
func WithFCMBaseURL(base string) FCMOption {
	return func(s *FCMSender) { s.endpoint = base + s.endpoint[len("https://fcm.googleapis.com"):] }
}

// NewFCMSender reads a service-account key (JSON). The key file stays
// outside the repository; FCM_CREDENTIALS_FILE names it.
func NewFCMSender(ctx context.Context, projectID string, serviceAccountJSON []byte, opts ...FCMOption) (*FCMSender, error) {
	if projectID == "" {
		return nil, errors.New("fcm: project id is required")
	}
	credentials, err := google.CredentialsFromJSONWithType(ctx, serviceAccountJSON, google.ServiceAccount, fcmScope)
	if err != nil {
		return nil, fmt.Errorf("fcm: read service account: %w", err)
	}
	sender := &FCMSender{
		client:   oauth2.NewClient(ctx, credentials.TokenSource),
		endpoint: "https://fcm.googleapis.com/v1/projects/" + url.PathEscape(projectID) + "/messages:send",
		breaker:  resilience.NewBreaker("fcm", fcmBreakerThreshold, fcmOpenFor),
	}
	sender.client.Timeout = fcmTimeout
	sender.breaker.OnChange = metrics.RecordBreakerState
	for _, opt := range opts {
		opt(sender)
	}
	return sender, nil
}

type fcmRequest struct {
	Message fcmMessage `json:"message"`
}

type fcmMessage struct {
	// Exactly one of Token and FID is set: FCM HTTP v1 deprecates token in
	// favour of fid (installation IDs) but still accepts both.
	Token        string            `json:"token,omitempty"`
	FID          string            `json:"fid,omitempty"`
	Notification fcmNotification   `json:"notification"`
	Data         map[string]string `json:"data,omitempty"`
	Android      fcmAndroid        `json:"android"`
}

type fcmNotification struct {
	Title string `json:"title"`
	Body  string `json:"body"`
}

type fcmAndroid struct {
	Priority string `json:"priority"`
}

// fcmError is the error body FCM answers with; details carry the FCM code.
type fcmError struct {
	Error struct {
		Status  string `json:"status"`
		Message string `json:"message"`
		Details []struct {
			ErrorCode string `json:"errorCode"`
		} `json:"details"`
	} `json:"error"`
}

func (s *FCMSender) Send(ctx context.Context, device model.PushToken, message model.PushMessage) error {
	return s.breaker.Do(func() error {
		return fcmProvider.Call(ctx, "send", func(ctx context.Context) error {
			return s.send(ctx, device, message)
		})
	}, fcmFailure)
}

var fcmProvider = observability.Provider{Name: "fcm", IsFailure: fcmFailure}

// fcmStatusError is an FCM answer other than success or a rejected token.
type fcmStatusError struct {
	status  int
	message string
}

func (e *fcmStatusError) Error() string { return e.message }

// fcmFailure says whether an error means FCM itself is unwell: no answer,
// a 5xx or rate limiting. A rejected token is FCM working.
func fcmFailure(err error) bool {
	if errors.Is(err, domain.ErrPushTokenRejected) || errors.Is(err, context.Canceled) {
		return false
	}
	var statusErr *fcmStatusError
	if errors.As(err, &statusErr) {
		return statusErr.status >= http.StatusInternalServerError || statusErr.status == http.StatusTooManyRequests
	}
	return true
}

func (s *FCMSender) send(ctx context.Context, device model.PushToken, message model.PushMessage) error {
	target := fcmMessage{Token: device.Token}
	if device.Kind == model.PushKindFID {
		target = fcmMessage{FID: device.Token}
	}
	body, err := json.Marshal(fcmRequest{Message: fcmMessage{
		Token:        target.Token,
		FID:          target.FID,
		Notification: fcmNotification{Title: message.Title, Body: message.Body},
		Data:         message.Data,
		Android:      fcmAndroid{Priority: "HIGH"},
	}})
	if err != nil {
		return fmt.Errorf("fcm: encode message: %w", err)
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, s.endpoint, bytes.NewReader(body))
	if err != nil {
		return fmt.Errorf("fcm: build request: %w", err)
	}
	req.Header.Set("Content-Type", "application/json")
	resp, err := s.client.Do(req)
	if err != nil {
		return fmt.Errorf("fcm: send: %w", err)
	}
	defer resp.Body.Close()
	if resp.StatusCode == http.StatusOK {
		_, _ = io.Copy(io.Discard, resp.Body)
		return nil
	}
	payload, _ := io.ReadAll(io.LimitReader(resp.Body, 64<<10))
	var parsed fcmError
	_ = json.Unmarshal(payload, &parsed)
	for _, detail := range parsed.Error.Details {
		// UNREGISTERED: the app was uninstalled or the token expired.
		// INVALID_ARGUMENT here means a malformed token.
		if detail.ErrorCode == "UNREGISTERED" || detail.ErrorCode == "INVALID_ARGUMENT" {
			return fmt.Errorf("fcm: %s: %w", detail.ErrorCode, domain.ErrPushTokenRejected)
		}
	}
	if resp.StatusCode == http.StatusNotFound {
		return fmt.Errorf("fcm: token not found: %w", domain.ErrPushTokenRejected)
	}
	return &fcmStatusError{
		status:  resp.StatusCode,
		message: fmt.Sprintf("fcm: status %d %s: %s", resp.StatusCode, parsed.Error.Status, parsed.Error.Message),
	}
}
