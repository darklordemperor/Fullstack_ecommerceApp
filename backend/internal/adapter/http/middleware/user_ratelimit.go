package middleware

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// PerUserLimit limits a group of signed-in actions per account on top of the
// per-IP limit, so one account cannot flood an action from many addresses:
// follow toggles that churn follower counts, or coupon quotes used to guess
// codes. It must run after authentication; a request without a signed-in user
// passes through for the auth middleware's answer to stand.
func (rl *RateLimiter) PerUserLimit() gin.HandlerFunc {
	return func(c *gin.Context) {
		value, _ := c.Get("user_id")
		userID, _ := value.(model.ID)
		if !userID.IsZero() && !rl.allowRequest(c.Request.Context(), "user:"+userID.Hex()) {
			c.Header("Retry-After", retryAfterSeconds(rl))
			httpx.Error(c, http.StatusTooManyRequests, httpx.CodeRateLimited,
				"too many requests from this account, please try again later")
			c.Abort()
			return
		}
		c.Next()
	}
}
