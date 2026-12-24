package middleware

import (
	"errors"
	"fmt"
	"net/http"
	"strings"
	"time"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"
)

type Claims struct {
	UserID string   `json:"user_id"`
	Email  string   `json:"email"`
	Role   []string `json:"role"`
	// SessionID names the sign-in; tokens from before it existed have none.
	SessionID string `json:"sid,omitempty"`
	jwt.RegisteredClaims
}

// GenerateSessionToken signs an access token for one of the user's sign-ins.
func GenerateSessionToken(
	secret, userID, email string, role []string, sessionID string, ttl time.Duration,
) (string, error) {
	claims := Claims{
		UserID:    userID,
		Email:     email,
		Role:      role,
		SessionID: sessionID,
		RegisteredClaims: jwt.RegisteredClaims{
			ExpiresAt: jwt.NewNumericDate(time.Now().Add(ttl)),
			IssuedAt:  jwt.NewNumericDate(time.Now()),
		},
	}
	return jwt.NewWithClaims(jwt.SigningMethodHS256, claims).SignedString([]byte(secret))
}

// GenerateToken signs an access token that belongs to no session.
func GenerateToken(secret, userID, email string, role []string, ttl time.Duration) (string, error) {
	return GenerateSessionToken(secret, userID, email, role, "", ttl)
}

// SessionID is the sign-in the request's access token belongs to, zero when
// the token does not say.
func SessionID(c *gin.Context) model.ID {
	id, _ := c.Value("session_id").(model.ID)
	return id
}

func Auth(secret string) gin.HandlerFunc {
	return authenticate(secret, nil)
}

// Authenticated validates the JWT and confirms that its user still exists and
// is active. Production protected routes use this form so a ban takes effect
// immediately instead of waiting for an already-issued access token to expire.
func Authenticated(secret string, users domain.UserRepository) gin.HandlerFunc {
	return authenticate(secret, users)
}

func authenticate(secret string, users domain.UserRepository) gin.HandlerFunc {
	return func(c *gin.Context) {
		header := c.GetHeader("Authorization")
		if !strings.HasPrefix(header, "Bearer ") {
			abortError(c, http.StatusUnauthorized, httpx.CodeUnauthorized, "missing bearer token")
			return
		}
		tokenString := strings.TrimPrefix(header, "Bearer ")
		claims := &Claims{}
		token, err := jwt.ParseWithClaims(tokenString, claims, func(token *jwt.Token) (interface{}, error) {
			if token.Method != jwt.SigningMethodHS256 {
				return nil, errors.New("unexpected signing method")
			}
			return []byte(secret), nil
		})
		if err != nil || !token.Valid {
			abortError(c, http.StatusUnauthorized, httpx.CodeUnauthorized, "invalid or expired token")
			return
		}
		userID, err := model.IDFromHex(claims.UserID)
		if err != nil {
			abortError(c, http.StatusUnauthorized, httpx.CodeUnauthorized, "invalid token subject")
			return
		}
		c.Set("user_id", userID)
		c.Set("email", claims.Email)
		c.Set("role", claims.Role)
		sessionID, err := model.IDFromHex(claims.SessionID)
		if err == nil {
			c.Set("session_id", sessionID)
		}
		if users != nil {
			user, err := users.FindByID(c.Request.Context(), userID)
			if err != nil {
				abortLookupFailed(c, err)
				return
			}
			if user == nil || user.Banned {
				abortError(
					c,
					http.StatusForbidden,
					httpx.CodeForbidden,
					"account is not allowed to perform this action",
				)
				return
			}
			if user.DeletedAt != nil {
				abortError(c, http.StatusUnauthorized, httpx.CodeUnauthorized, "account was deleted")
				return
			}
			if issuedBeforePasswordChange(claims, user) {
				abortError(
					c,
					http.StatusUnauthorized,
					httpx.CodeUnauthorized,
					"session ended after a password change",
				)
				return
			}
			if user.SessionEnded(sessionID) {
				abortError(c, http.StatusUnauthorized, httpx.CodeUnauthorized, "this device was signed out")
				return
			}
		}
		c.Next()
	}
}

// issuedBeforePasswordChange reports whether an access token predates the
// user's last password change. JWT issue times have whole-second precision,
// so the change time is truncated the same way: the token issued to the device
// that made the change, in the same second, stays valid.
func issuedBeforePasswordChange(claims *Claims, user *model.User) bool {
	if user.PasswordChangedAt == nil {
		return false
	}
	if claims.IssuedAt == nil {
		return true
	}
	return claims.IssuedAt.Before(user.PasswordChangedAt.Truncate(time.Second))
}

func RequireRole(role string, users domain.UserRepository) gin.HandlerFunc {
	return func(c *gin.Context) {
		userID := c.MustGet("user_id").(model.ID)
		user, err := users.FindByID(c.Request.Context(), userID)
		if err != nil {
			abortLookupFailed(c, err)
			return
		}
		if user == nil || user.Banned {
			abortError(
				c,
				http.StatusForbidden,
				httpx.CodeForbidden,
				"account is not allowed to perform this action",
			)
			return
		}
		if !contains(user.Role, role) {
			abortError(c, http.StatusForbidden, httpx.CodeForbidden, "insufficient role")
			return
		}
		if role == "seller" {
			if user.SellerStatus != "approved" {
				abortError(c, http.StatusForbidden, httpx.CodeForbidden, "seller approval required")
				return
			}
		}
		c.Next()
	}
}

// abortLookupFailed refuses a request whose account could not be read. That is
// our fault, not the account's: a 403 would tell customers they are banned
// during a database outage and hide it from the error rate.
func abortLookupFailed(c *gin.Context, err error) {
	_ = c.Error(fmt.Errorf("load account for authorization: %w", err))
	abortError(c, http.StatusInternalServerError, httpx.CodeInternal, "internal server error")
}

func abortError(c *gin.Context, status int, code, message string) {
	httpx.Error(c, status, code, message)
	c.Abort()
}

func contains(values []string, target string) bool {
	for _, value := range values {
		if value == target {
			return true
		}
	}
	return false
}
