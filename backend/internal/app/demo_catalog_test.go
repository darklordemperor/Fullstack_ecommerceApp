package app

import (
	"bytes"
	"image/png"
	"testing"

	"ecommerce/backend/internal/adapter/imaging"
)

func TestDemoProductPhotoIsAnUploadableImage(t *testing.T) {
	t.Parallel()

	first, err := demoProductPhoto(demoProducts[0])
	if err != nil {
		t.Fatalf("render photo: %v", err)
	}
	decoded, err := png.Decode(bytes.NewReader(first))
	if err != nil {
		t.Fatalf("decode photo: %v", err)
	}
	if bounds := decoded.Bounds(); bounds.Dx() != demoPhotoSize || bounds.Dy() != demoPhotoSize {
		t.Fatalf("photo size = %dx%d, want %dx%d", bounds.Dx(), bounds.Dy(), demoPhotoSize, demoPhotoSize)
	}
	if _, err := imaging.NewProcessor().Normalize(first); err != nil {
		t.Fatalf("upload processor rejected the photo: %v", err)
	}

	// Stored images are keyed by content hash, so every product needs its own.
	second, err := demoProductPhoto(demoProducts[1])
	if err != nil {
		t.Fatalf("render second photo: %v", err)
	}
	if bytes.Equal(first, second) {
		t.Fatal("different products rendered the same photo")
	}
}

func TestDemoProductsCoverTheStatesScreensNeed(t *testing.T) {
	t.Parallel()

	var variants, soldOut, lowStock int
	categories := map[string]bool{}
	for _, product := range demoProducts {
		categories[product.category] = true
		switch {
		case len(product.variants) > 0:
			variants++
		case product.stock == 0:
			soldOut++
		case product.stock <= 5:
			lowStock++
		}
	}
	if len(demoProducts) != 10 || variants != 1 || soldOut != 1 || lowStock < 1 || len(categories) < 4 {
		t.Fatalf("demo products: %d total, %d with variants, %d sold out, %d low stock, %d categories",
			len(demoProducts), variants, soldOut, lowStock, len(categories))
	}
}
