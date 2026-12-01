// Package imaging validates uploaded images and re-encodes them as JPEG at
// display and thumbnail size. Re-encoding drops all metadata (EXIF location,
// camera serials) and any data hidden after the image.
package imaging

import (
	"bytes"
	"errors"
	"fmt"
	"image"
	"image/color"
	"image/jpeg"
	_ "image/png" // register the PNG decoder
	"math"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"golang.org/x/image/draw"
	_ "golang.org/x/image/webp" // register the WebP decoder
)

const (
	// maxSourcePixels rejects decompression bombs before decoding: a small
	// file can declare dimensions that would need gigabytes of memory.
	maxSourcePixels = 40_000_000
	fullEdge        = 1600
	thumbnailEdge   = 400
	fullQuality     = 82
	thumbQuality    = 78
)

var supportedFormats = map[string]bool{"jpeg": true, "png": true, "webp": true}

type Processor struct{}

func NewProcessor() Processor { return Processor{} }

var _ domain.ImageProcessor = Processor{}

func (Processor) Normalize(data []byte) (*model.ProcessedImage, error) {
	if len(data) == 0 {
		return nil, domain.ErrInvalidImage
	}
	if len(data) > model.MaxImageUploadBytes {
		return nil, domain.ErrImageTooLarge
	}
	config, format, err := image.DecodeConfig(bytes.NewReader(data))
	if err != nil || !supportedFormats[format] {
		return nil, domain.ErrInvalidImage
	}
	if config.Width <= 0 || config.Height <= 0 {
		return nil, domain.ErrInvalidImage
	}
	if config.Width*config.Height > maxSourcePixels {
		return nil, domain.ErrImageTooLarge
	}
	source, _, err := image.Decode(bytes.NewReader(data))
	if err != nil {
		return nil, domain.ErrInvalidImage
	}
	full := resize(source, fullEdge)
	thumbnail := resize(source, thumbnailEdge)
	fullBytes, err := encodeJPEG(full, fullQuality)
	if err != nil {
		return nil, err
	}
	thumbBytes, err := encodeJPEG(thumbnail, thumbQuality)
	if err != nil {
		return nil, err
	}
	bounds := full.Bounds()
	return &model.ProcessedImage{
		Full: fullBytes, Thumbnail: thumbBytes,
		Width: bounds.Dx(), Height: bounds.Dy(),
	}, nil
}

// resize shrinks src so its longest edge is at most edge (never enlarging)
// and paints it on white, since JPEG has no transparency.
func resize(src image.Image, edge int) *image.RGBA {
	bounds := src.Bounds()
	width, height := bounds.Dx(), bounds.Dy()
	scale := math.Min(1, float64(edge)/float64(max(width, height)))
	targetWidth := max(1, int(math.Round(float64(width)*scale)))
	targetHeight := max(1, int(math.Round(float64(height)*scale)))
	dst := image.NewRGBA(image.Rect(0, 0, targetWidth, targetHeight))
	draw.Draw(dst, dst.Bounds(), image.NewUniform(color.White), image.Point{}, draw.Src)
	draw.CatmullRom.Scale(dst, dst.Bounds(), src, bounds, draw.Over, nil)
	return dst
}

func encodeJPEG(img image.Image, quality int) ([]byte, error) {
	var out bytes.Buffer
	if err := jpeg.Encode(&out, img, &jpeg.Options{Quality: quality}); err != nil {
		return nil, fmt.Errorf("encode jpeg: %w", errors.Join(domain.ErrInvalidImage, err))
	}
	return out.Bytes(), nil
}
