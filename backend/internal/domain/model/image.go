package model

import "strings"

// Image purposes select the storage prefix and who may upload.
const (
	ImagePurposeProduct = "product"
	ImagePurposeProfile = "profile"
	ImagePurposeReview  = "review"
	ImagePurposeChat    = "chat"
	ImagePurposeReturn  = "return"
	ImagePurposeSupport = "support"
	ImagePurposeBanner  = "banner"
)

// PrivateImagePurposes are the photos only the people involved may see. Their
// links work without signing in, so their names are random.
var PrivateImagePurposes = []string{ImagePurposeChat, ImagePurposeReturn, ImagePurposeSupport}

// MaxImageUploadBytes bounds one uploaded file before decoding.
const MaxImageUploadBytes = 10 << 20

// MaxImageURLLength bounds a stored image reference.
const MaxImageURLLength = 2048

// ProcessedImage is an upload re-encoded as JPEG without metadata, at
// display size plus a list thumbnail.
type ProcessedImage struct {
	Full      []byte
	Thumbnail []byte
	Width     int
	Height    int
}

// UploadedImage is what clients store and render. ThumbnailURL is the same
// image at list size; it is always URL with "-thumb" before ".jpg".
type UploadedImage struct {
	URL          string `json:"url"`
	ThumbnailURL string `json:"thumbnail_url"`
	Width        int    `json:"width"`
	Height       int    `json:"height"`
}

// ThumbnailURLFor returns the thumbnail stored beside an uploaded image:
// the same URL with "-thumb" before ".jpg".
func ThumbnailURLFor(url string) string {
	return strings.TrimSuffix(url, ".jpg") + "-thumb.jpg"
}

// IsInlineImage reports a legacy base64 data URL stored inside a document.
func IsInlineImage(value string) bool {
	return strings.HasPrefix(strings.TrimSpace(value), "data:")
}

// ValidImageReference accepts an http(s) URL or a path under /media/ (served
// by the API itself) and rejects inline data and other schemes.
func ValidImageReference(value string) bool {
	if value == "" || len(value) > MaxImageURLLength || strings.ContainsAny(value, " \t\r\n") {
		return false
	}
	return strings.HasPrefix(value, "https://") ||
		strings.HasPrefix(value, "http://") ||
		(strings.HasPrefix(value, "/media/") && !strings.Contains(value, ".."))
}
