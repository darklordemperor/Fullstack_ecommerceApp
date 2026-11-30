package handler

import (
	"os"
	"testing"

	"github.com/gin-gonic/gin"
)

// TestMain sets gin's global mode once. Setting it inside tests that run in
// parallel is a data race that `go test -race` reports.
func TestMain(m *testing.M) {
	gin.SetMode(gin.TestMode)
	os.Exit(m.Run())
}
