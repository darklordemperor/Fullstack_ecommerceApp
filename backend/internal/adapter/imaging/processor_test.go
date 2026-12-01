package imaging

import (
	"bytes"
	"encoding/binary"
	"errors"
	"hash/crc32"
	"image"
	"image/color"
	"image/gif"
	"image/jpeg"
	"image/png"
	"testing"

	"ecommerce/backend/internal/domain"
)

func encodePNG(t *testing.T, img image.Image) []byte {
	t.Helper()
	var out bytes.Buffer
	if err := png.Encode(&out, img); err != nil {
		t.Fatalf("encode png: %v", err)
	}
	return out.Bytes()
}

func TestNormalizeResizesToDisplayAndThumbnailJPEG(t *testing.T) {
	source := image.NewRGBA(image.Rect(0, 0, 3000, 1000))
	result, err := NewProcessor().Normalize(encodePNG(t, source))
	if err != nil {
		t.Fatalf("normalize: %v", err)
	}
	if result.Width != 1600 || result.Height != 533 {
		t.Fatalf("display size should fit 1600px, got %dx%d", result.Width, result.Height)
	}
	full, format, err := image.Decode(bytes.NewReader(result.Full))
	if err != nil || format != "jpeg" || full.Bounds().Dx() != 1600 {
		t.Fatalf("full image should be a 1600px JPEG: format=%q err=%v", format, err)
	}
	thumb, format, err := image.Decode(bytes.NewReader(result.Thumbnail))
	if err != nil || format != "jpeg" || thumb.Bounds().Dx() != 400 || thumb.Bounds().Dy() != 133 {
		t.Fatalf("thumbnail should be a 400px JPEG: format=%q err=%v", format, err)
	}
}

func TestNormalizeNeverEnlargesSmallImages(t *testing.T) {
	result, err := NewProcessor().Normalize(encodePNG(t, image.NewRGBA(image.Rect(0, 0, 120, 80))))
	if err != nil {
		t.Fatalf("normalize: %v", err)
	}
	if result.Width != 120 || result.Height != 80 {
		t.Fatalf("small image should keep its size, got %dx%d", result.Width, result.Height)
	}
}

func TestNormalizePaintsTransparencyWhite(t *testing.T) {
	source := image.NewNRGBA(image.Rect(0, 0, 10, 10)) // fully transparent
	result, err := NewProcessor().Normalize(encodePNG(t, source))
	if err != nil {
		t.Fatalf("normalize: %v", err)
	}
	decoded, err := jpeg.Decode(bytes.NewReader(result.Full))
	if err != nil {
		t.Fatalf("decode: %v", err)
	}
	r, g, b, _ := decoded.At(5, 5).RGBA()
	if r < 0xf000 || g < 0xf000 || b < 0xf000 {
		t.Fatalf("transparent pixels should become white, got %v", decoded.At(5, 5))
	}
}

func TestNormalizeStripsMetadata(t *testing.T) {
	var source bytes.Buffer
	img := image.NewRGBA(image.Rect(0, 0, 64, 64))
	img.Set(1, 1, color.RGBA{R: 200, A: 255})
	if err := jpeg.Encode(&source, img, nil); err != nil {
		t.Fatalf("encode jpeg: %v", err)
	}
	// Insert an EXIF APP1 segment carrying a location marker after SOI.
	payload := []byte("Exif\x00\x00GPS-LATITUDE-13.7563")
	segment := []byte{0xFF, 0xE1, 0, 0}
	binary.BigEndian.PutUint16(segment[2:], uint16(len(payload)+2))
	withExif := append(append(append([]byte{}, source.Bytes()[:2]...), segment...), payload...)
	withExif = append(withExif, source.Bytes()[2:]...)
	if _, err := jpeg.Decode(bytes.NewReader(withExif)); err != nil {
		t.Fatalf("fixture should still be a valid JPEG: %v", err)
	}

	result, err := NewProcessor().Normalize(withExif)
	if err != nil {
		t.Fatalf("normalize: %v", err)
	}
	for name, data := range map[string][]byte{"full": result.Full, "thumbnail": result.Thumbnail} {
		if bytes.Contains(data, []byte("GPS-LATITUDE")) || bytes.Contains(data, []byte("Exif")) {
			t.Fatalf("%s image kept the EXIF metadata", name)
		}
	}
}

func TestNormalizeRejectsUnsupportedData(t *testing.T) {
	var gifData bytes.Buffer
	if err := gif.Encode(&gifData, image.NewPaletted(image.Rect(0, 0, 4, 4), []color.Color{color.Black}), nil); err != nil {
		t.Fatalf("encode gif: %v", err)
	}
	for name, data := range map[string][]byte{
		"empty":     nil,
		"text":      []byte("not an image"),
		"gif":       gifData.Bytes(),
		"truncated": encodePNG(t, image.NewRGBA(image.Rect(0, 0, 50, 50)))[:40],
	} {
		t.Run(name, func(t *testing.T) {
			if _, err := NewProcessor().Normalize(data); !errors.Is(err, domain.ErrInvalidImage) {
				t.Fatalf("expected ErrInvalidImage, got %v", err)
			}
		})
	}
}

// A PNG header may declare dimensions far larger than the file; decoding it
// would allocate gigabytes, so it is refused from the header alone.
func TestNormalizeRejectsDecompressionBombs(t *testing.T) {
	ihdr := make([]byte, 13)
	binary.BigEndian.PutUint32(ihdr[0:], 20_000)
	binary.BigEndian.PutUint32(ihdr[4:], 20_000)
	ihdr[8], ihdr[9] = 8, 2 // 8-bit RGB
	chunk := func(kind string, data []byte) []byte {
		out := make([]byte, 4, 12+len(data))
		binary.BigEndian.PutUint32(out, uint32(len(data)))
		out = append(out, kind...)
		out = append(out, data...)
		crc := crc32.ChecksumIEEE(append([]byte(kind), data...))
		return binary.BigEndian.AppendUint32(out, crc)
	}
	bomb := append([]byte("\x89PNG\r\n\x1a\n"), chunk("IHDR", ihdr)...)
	if _, err := NewProcessor().Normalize(bomb); !errors.Is(err, domain.ErrImageTooLarge) {
		t.Fatalf("expected ErrImageTooLarge, got %v", err)
	}
}
