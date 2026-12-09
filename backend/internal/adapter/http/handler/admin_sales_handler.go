package handler

import (
	"net/http"

	"ecommerce/backend/internal/application/usecase"
	"github.com/gin-gonic/gin"
)

// AdminSalesHandler serves the admin sales dashboard.
type AdminSalesHandler struct {
	sales *usecase.AdminSalesUsecase
}

func NewAdminSalesHandler(sales *usecase.AdminSalesUsecase) *AdminSalesHandler {
	return &AdminSalesHandler{sales: sales}
}

// Report answers GET /admin/sales?from=YYYY-MM-DD&to=YYYY-MM-DD (inclusive
// Bangkok dates; both or neither).
func (h *AdminSalesHandler) Report(c *gin.Context) {
	report, err := h.sales.Report(c.Request.Context(), c.Query("from"), c.Query("to"))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": report, "message": "admin sales report loaded"})
}
