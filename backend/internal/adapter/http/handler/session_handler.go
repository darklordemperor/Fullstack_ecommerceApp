package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/adapter/http/middleware"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// deviceNameHeader is how the app names the device it runs on; browsers are
// read from their user agent.
const deviceNameHeader = "X-Device-Name"

func deviceName(c *gin.Context) string {
	return model.DeviceName(c.GetHeader(deviceNameHeader), c.Request.UserAgent())
}

// SessionHandler serves the user's signed-in devices.
type SessionHandler struct {
	sessions *usecase.SessionUsecase
}

func NewSessionHandler(sessions *usecase.SessionUsecase) *SessionHandler {
	return &SessionHandler{sessions: sessions}
}

func (h *SessionHandler) List(c *gin.Context) {
	sessions, err := h.sessions.List(
		c.Request.Context(), c.MustGet("user_id").(model.ID), middleware.SessionID(c),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": sessions, "message": "sessions loaded"})
}

// End signs out one device.
func (h *SessionHandler) End(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.sessions.End(c.Request.Context(), c.MustGet("user_id").(model.ID), id); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"ended": 1}, "message": "device signed out"})
}

// EndOthers signs out every device but this one.
func (h *SessionHandler) EndOthers(c *gin.Context) {
	current := middleware.SessionID(c)
	if current.IsZero() {
		// An access token from before sessions existed does not say which one
		// to keep. Clients renew their token on a 401 and try again.
		httpx.Error(c, http.StatusUnauthorized, httpx.CodeUnauthorized, "renew the access token first")
		return
	}
	ended, err := h.sessions.EndOthers(c.Request.Context(), c.MustGet("user_id").(model.ID), current)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"ended": ended}, "message": "other devices signed out"})
}
