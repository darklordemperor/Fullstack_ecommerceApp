package handler

import (
	"errors"
	"io"
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type ImageHandler struct {
	images *usecase.ImageUsecase
}

func NewImageHandler(images *usecase.ImageUsecase) *ImageHandler {
	return &ImageHandler{images: images}
}

// UploadProductImage stores a product photo for an approved seller and
// returns its references for the product's images list.
func (h *ImageHandler) UploadProductImage(c *gin.Context) {
	data, ok := readImageUpload(c)
	if !ok {
		return
	}
	uploaded, err := h.images.Upload(c.Request.Context(), model.ImagePurposeProduct, data)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": uploaded, "message": "image uploaded"})
}

// UploadProfileImage stores a photo and makes it the caller's profile image.
func (h *ImageHandler) UploadProfileImage(c *gin.Context) {
	data, ok := readImageUpload(c)
	if !ok {
		return
	}
	uploaded, err := h.images.UploadProfileImage(
		c.Request.Context(), c.MustGet("user_id").(model.ID), data,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": uploaded, "message": "profile image updated"})
}

// readImageUpload reads the multipart "file" field, refusing bodies larger
// than one image plus form overhead before buffering them.
func readImageUpload(c *gin.Context) ([]byte, bool) {
	c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, model.MaxImageUploadBytes+64<<10)
	header, err := c.FormFile("file")
	if err != nil {
		var tooLarge *http.MaxBytesError
		if errors.As(err, &tooLarge) {
			respondError(c, domain.ErrImageTooLarge)
			return nil, false
		}
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "send the image as multipart field \"file\"")
		return nil, false
	}
	if header.Size > model.MaxImageUploadBytes {
		respondError(c, domain.ErrImageTooLarge)
		return nil, false
	}
	file, err := header.Open()
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "the uploaded file could not be read")
		return nil, false
	}
	defer file.Close()
	data, err := io.ReadAll(io.LimitReader(file, model.MaxImageUploadBytes+1))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "the uploaded file could not be read")
		return nil, false
	}
	if len(data) > model.MaxImageUploadBytes {
		respondError(c, domain.ErrImageTooLarge)
		return nil, false
	}
	return data, true
}
