package middleware

import (
	"bytes"
	"encoding/json"
	"io"
	"net/http"
	"strconv"
	"strings"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// maxEmailProbeBytes bounds how much of a request body is buffered to find
// the email. Auth bodies are a few hundred bytes.
const maxEmailProbeBytes = 64 << 10

// PerAccountLimit limits auth and emailed-code requests per account on top of
// the per-IP limit, so rotating addresses cannot brute-force one account's
// password or code, or flood one inbox. The key is the lower-cased `email` of
// a JSON body, otherwise the signed-in user. Requests with neither pass
// through for the handler to validate.
//
// The limit is applied the same way whether or not an account exists, so a
// 429 never tells a caller which emails are registered.
func (rl *RateLimiter) PerAccountLimit() gin.HandlerFunc {
	return func(c *gin.Context) {
		key := accountKey(c)
		if key != "" && !rl.allowRequest(c.Request.Context(), key) {
			c.Header("Retry-After", retryAfterSeconds(rl))
			httpx.Error(c, http.StatusTooManyRequests, httpx.CodeRateLimited,
				"too many attempts for this account, please try again later")
			c.Abort()
			return
		}
		c.Next()
	}
}

func accountKey(c *gin.Context) string {
	if email := bodyEmail(c); email != "" {
		return "email:" + email
	}
	if value, ok := c.Get("user_id"); ok {
		if id, ok := value.(model.ID); ok && !id.IsZero() {
			return "user:" + id.Hex()
		}
	}
	return ""
}

// bodyEmail reads the email field of a JSON body and restores the body for
// the handler.
func bodyEmail(c *gin.Context) string {
	if c.Request.Body == nil || !strings.Contains(c.GetHeader("Content-Type"), "json") {
		return ""
	}
	raw, err := io.ReadAll(io.LimitReader(c.Request.Body, maxEmailProbeBytes+1))
	rest := c.Request.Body
	c.Request.Body = struct {
		io.Reader
		io.Closer
	}{io.MultiReader(bytes.NewReader(raw), rest), rest}
	if err != nil || len(raw) > maxEmailProbeBytes {
		return ""
	}
	var probe struct {
		Email string `json:"email"`
	}
	if json.Unmarshal(raw, &probe) != nil {
		return ""
	}
	return strings.ToLower(strings.TrimSpace(probe.Email))
}

// retryAfterSeconds is the time one token takes to refill, at least 1s.
func retryAfterSeconds(rl *RateLimiter) string {
	seconds := 1
	if rl.rate > 0 {
		if s := int(1/rl.rate + 0.999); s > seconds {
			seconds = s
		}
	}
	return strconv.Itoa(seconds)
}
