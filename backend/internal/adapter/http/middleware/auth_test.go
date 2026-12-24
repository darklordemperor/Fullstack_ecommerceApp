package middleware

import (
	"context"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	"ecommerce/backend/internal/domain/model"
)

func TestGenerateTokenAndAuthMiddlewareInjectsClaims(t *testing.T) {
	gin.SetMode(gin.TestMode)

	secret := "unit-test-secret"
	userID := model.NewID()
	token, err := GenerateToken(secret, userID.Hex(), "seller@example.com", []string{"customer", "seller"}, time.Hour)
	if err != nil {
		t.Fatalf("GenerateToken returned error: %v", err)
	}

	router := gin.New()
	router.GET("/protected", Auth(secret), func(c *gin.Context) {
		gotID := c.MustGet("user_id").(model.ID)
		if gotID != userID {
			t.Fatalf("expected user id %s, got %s", userID.Hex(), gotID.Hex())
		}
		roles := c.MustGet("role").([]string)
		if len(roles) != 2 || roles[0] != "customer" || roles[1] != "seller" {
			t.Fatalf("unexpected roles: %v", roles)
		}
		c.JSON(http.StatusOK, gin.H{"ok": true})
	})

	req := httptest.NewRequest(http.MethodGet, "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+token)
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf("expected status 200, got %d body=%s", rec.Code, rec.Body.String())
	}
}

func TestRequireRoleRejectsCustomerFromAdminOperation(t *testing.T) {
	gin.SetMode(gin.TestMode)
	userID := model.NewID()
	token, err := GenerateToken("secret", userID.Hex(), "buyer@example.com", []string{"customer"}, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	users := &roleUserRepo{user: &model.User{ID: userID, Role: []string{"customer"}}}
	router := gin.New()
	router.POST("/seller-approve", Auth("secret"), RequireRole("admin", users), func(c *gin.Context) {
		c.Status(http.StatusNoContent)
	})

	req := httptest.NewRequest(http.MethodPost, "/seller-approve", nil)
	req.Header.Set("Authorization", "Bearer "+token)
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, req)

	if rec.Code != http.StatusForbidden {
		t.Fatalf("expected customer to be rejected with 403, got %d", rec.Code)
	}
}

type roleUserRepo struct {
	user *model.User
	err  error
}

func (*roleUserRepo) Create(context.Context, *model.User) error { return nil }
func (*roleUserRepo) FindByEmail(context.Context, string) (*model.User, error) {
	return nil, nil
}
func (r *roleUserRepo) FindByID(context.Context, model.ID) (*model.User, error) {
	return r.user, r.err
}
func (*roleUserRepo) FindAll(context.Context) ([]model.User, error)   { return nil, nil }
func (*roleUserRepo) SetBanned(context.Context, model.ID, bool) error { return nil }
func (*roleUserRepo) UpdateProfile(context.Context, model.ID, model.UpdateProfileRequest) error {
	return nil
}
func (*roleUserRepo) ApplySeller(context.Context, model.ID, model.SellerApplyRequest) error {
	return nil
}
func (*roleUserRepo) ApproveSeller(context.Context, model.ID) error { return nil }

func (*roleUserRepo) MarkEmailVerified(context.Context, model.ID, time.Time) error { return nil }

func (*roleUserRepo) UpdatePassword(context.Context, model.ID, string, time.Time) error {
	return nil
}

func TestAuthMiddlewareRejectsMissingBearerToken(t *testing.T) {
	gin.SetMode(gin.TestMode)

	router := gin.New()
	router.GET("/protected", Auth("secret"), func(c *gin.Context) {
		t.Fatal("handler should not run without token")
	})

	req := httptest.NewRequest(http.MethodGet, "/protected", nil)
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, req)

	if rec.Code != http.StatusUnauthorized {
		t.Fatalf("expected status 401, got %d", rec.Code)
	}
}

func TestAuthMiddlewareRejectsInvalidToken(t *testing.T) {
	gin.SetMode(gin.TestMode)

	router := gin.New()
	router.GET("/protected", Auth("secret"), func(c *gin.Context) {
		t.Fatal("handler should not run for invalid token")
	})

	req := httptest.NewRequest(http.MethodGet, "/protected", nil)
	req.Header.Set("Authorization", "Bearer invalid-token")
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, req)

	if rec.Code != http.StatusUnauthorized {
		t.Fatalf("expected status 401, got %d", rec.Code)
	}
}

func TestAuthenticatedChecksCurrentAccountStatus(t *testing.T) {
	gin.SetMode(gin.TestMode)
	userID := model.NewID()
	token, err := GenerateToken(
		"secret",
		userID.Hex(),
		"buyer@example.com",
		[]string{"customer"},
		time.Hour,
	)
	if err != nil {
		t.Fatal(err)
	}

	tests := []struct {
		name       string
		repository *roleUserRepo
		wantStatus int
	}{
		{
			name:       "active account continues",
			repository: &roleUserRepo{user: &model.User{ID: userID}},
			wantStatus: http.StatusNoContent,
		},
		{
			name:       "banned account is forbidden",
			repository: &roleUserRepo{user: &model.User{ID: userID, Banned: true}},
			wantStatus: http.StatusForbidden,
		},
		{
			name:       "deleted account is forbidden",
			repository: &roleUserRepo{},
			wantStatus: http.StatusForbidden,
		},
		{
			name:       "repository failure is a server error",
			repository: &roleUserRepo{err: errors.New("database unavailable")},
			wantStatus: http.StatusInternalServerError,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			router := gin.New()
			router.GET(
				"/protected",
				Authenticated("secret", tt.repository),
				func(c *gin.Context) { c.Status(http.StatusNoContent) },
			)

			req := httptest.NewRequest(http.MethodGet, "/protected", nil)
			req.Header.Set("Authorization", "Bearer "+token)
			rec := httptest.NewRecorder()
			router.ServeHTTP(rec, req)

			if rec.Code != tt.wantStatus {
				t.Fatalf("status = %d, want %d: %s", rec.Code, tt.wantStatus, rec.Body.String())
			}
		})
	}
}

func TestAuthenticatedRejectsTokenIssuedBeforePasswordChange(t *testing.T) {
	gin.SetMode(gin.TestMode)
	userID := model.NewID()
	token, err := GenerateToken("secret", userID.Hex(), "buyer@example.com", []string{"customer"}, time.Hour)
	if err != nil {
		t.Fatal(err)
	}

	tests := []struct {
		name      string
		changedAt *time.Time
		want      int
	}{
		{name: "never changed", changedAt: nil, want: http.StatusNoContent},
		{name: "changed before token was issued", changedAt: timePtr(time.Now().Add(-2 * time.Second)), want: http.StatusNoContent},
		{name: "changed after token was issued", changedAt: timePtr(time.Now().Add(2 * time.Second)), want: http.StatusUnauthorized},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			users := &roleUserRepo{user: &model.User{
				ID: userID, Role: []string{"customer"}, PasswordChangedAt: tt.changedAt,
			}}
			router := gin.New()
			router.GET("/me", Authenticated("secret", users), func(c *gin.Context) {
				c.Status(http.StatusNoContent)
			})

			req := httptest.NewRequest(http.MethodGet, "/me", nil)
			req.Header.Set("Authorization", "Bearer "+token)
			rec := httptest.NewRecorder()
			router.ServeHTTP(rec, req)

			if rec.Code != tt.want {
				t.Fatalf("expected %d, got %d body=%s", tt.want, rec.Code, rec.Body.String())
			}
		})
	}
}

func timePtr(value time.Time) *time.Time { return &value }

func TestAuthenticatedRejectsDeletedAccount(t *testing.T) {
	gin.SetMode(gin.TestMode)
	userID := model.NewID()
	token, err := GenerateToken("secret", userID.Hex(), "gone@example.com", []string{"customer"}, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	users := &roleUserRepo{user: &model.User{ID: userID, Role: []string{"customer"}, DeletedAt: timePtr(time.Now())}}
	router := gin.New()
	router.GET("/me", Authenticated("secret", users), func(c *gin.Context) { c.Status(http.StatusNoContent) })

	req := httptest.NewRequest(http.MethodGet, "/me", nil)
	req.Header.Set("Authorization", "Bearer "+token)
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, req)

	if rec.Code != http.StatusUnauthorized {
		t.Fatalf("a deleted account's token must be rejected with 401, got %d", rec.Code)
	}
}

func (*roleUserRepo) Page(context.Context, model.PageRequest, model.UserListFilter) ([]model.User, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}

func TestFailedAccountLookupIsLoggedAndLeaksNothing(t *testing.T) {
	gin.SetMode(gin.TestMode)
	outage := errors.New("database unavailable")
	userID := model.NewID()
	token, err := GenerateToken("secret", userID.Hex(), "user@example.com", []string{"seller"}, time.Minute)
	if err != nil {
		t.Fatal(err)
	}
	broken := &roleUserRepo{err: outage}
	for name, guards := range map[string][]gin.HandlerFunc{
		"authentication": {Authenticated("secret", broken)},
		"role check":     {Auth("secret"), RequireRole("seller", broken)},
	} {
		t.Run(name, func(t *testing.T) {
			var logged []*gin.Error
			router := gin.New()
			router.Use(func(c *gin.Context) {
				c.Next()
				logged = c.Errors
			})
			router.Use(guards...)
			router.GET("/protected", func(*gin.Context) { t.Error("the handler must not run") })

			req := httptest.NewRequest(http.MethodGet, "/protected", nil)
			req.Header.Set("Authorization", "Bearer "+token)
			rec := httptest.NewRecorder()
			router.ServeHTTP(rec, req)

			if rec.Code != http.StatusInternalServerError {
				t.Fatalf("status = %d, want 500: %s", rec.Code, rec.Body.String())
			}
			if strings.Contains(rec.Body.String(), outage.Error()) {
				t.Errorf("the response leaks the cause: %s", rec.Body.String())
			}
			if len(logged) != 1 || !errors.Is(logged[0].Err, outage) {
				t.Errorf("errors for the request log = %v, want the outage", logged)
			}
		})
	}
}

func TestAuthenticatedRefusesASignedOutSession(t *testing.T) {
	gin.SetMode(gin.TestMode)
	user := &model.User{ID: model.NewID(), Role: []string{"customer"}}
	ended, open := model.NewID(), model.NewID()
	user.EndedSessions = []model.EndedSession{{ID: ended, At: time.Now()}}
	router := gin.New()
	router.GET("/me", Authenticated("secret", &roleUserRepo{user: user}), func(c *gin.Context) {
		c.String(http.StatusOK, SessionID(c).Hex())
	})
	for _, test := range []struct {
		session string
		want    int
	}{
		{ended.Hex(), http.StatusUnauthorized},
		{open.Hex(), http.StatusOK},
		{"", http.StatusOK},
	} {
		token, err := GenerateSessionToken("secret", user.ID.Hex(), "a@b.com", user.Role, test.session, time.Hour)
		if err != nil {
			t.Fatal(err)
		}
		req := httptest.NewRequest(http.MethodGet, "/me", nil)
		req.Header.Set("Authorization", "Bearer "+token)
		rec := httptest.NewRecorder()
		router.ServeHTTP(rec, req)
		if rec.Code != test.want || (rec.Code == http.StatusOK && rec.Body.String() != test.session) {
			t.Errorf("session %q: %d %s, want %d", test.session, rec.Code, rec.Body, test.want)
		}
	}
}
