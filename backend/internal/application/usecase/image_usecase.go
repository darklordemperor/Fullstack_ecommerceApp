package usecase

import (
	"context"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"log/slog"
	"regexp"
	"strings"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// ProfileImageRepository stores the reference of a user's profile photo.
type ProfileImageRepository interface {
	SetProfileImage(ctx context.Context, userID model.ID, url string) error
}

// ImageUsecase turns uploads into stored files and moves legacy inline
// images out of MongoDB documents.
type ImageUsecase struct {
	processor domain.ImageProcessor
	store     domain.ImageStore
	profiles  ProfileImageRepository
	legacy    domain.LegacyImageRepository
}

func NewImageUsecase(
	processor domain.ImageProcessor,
	store domain.ImageStore,
	profiles ProfileImageRepository,
) *ImageUsecase {
	return &ImageUsecase{processor: processor, store: store, profiles: profiles}
}

func (u *ImageUsecase) WithLegacyImages(legacy domain.LegacyImageRepository) *ImageUsecase {
	u.legacy = legacy
	return u
}

// Upload validates, re-encodes and stores an image for purpose and returns
// its references. Keys are content hashes, so the same picture uploaded twice
// shares one file.
func (u *ImageUsecase) Upload(ctx context.Context, purpose string, data []byte) (*model.UploadedImage, error) {
	if purpose != model.ImagePurposeProduct && purpose != model.ImagePurposeProfile &&
		purpose != model.ImagePurposeReview {
		return nil, domain.ErrInvalidImage
	}
	processed, err := u.processor.Normalize(data)
	if err != nil {
		return nil, err
	}
	return u.put(ctx, purpose, processed)
}

// UploadProfileImage stores the photo and makes it the user's profile image.
func (u *ImageUsecase) UploadProfileImage(
	ctx context.Context,
	userID model.ID,
	data []byte,
) (*model.UploadedImage, error) {
	uploaded, err := u.Upload(ctx, model.ImagePurposeProfile, data)
	if err != nil {
		return nil, err
	}
	if err := u.profiles.SetProfileImage(ctx, userID, uploaded.URL); err != nil {
		return nil, err
	}
	return uploaded, nil
}

func (u *ImageUsecase) put(
	ctx context.Context,
	purpose string,
	processed *model.ProcessedImage,
) (*model.UploadedImage, error) {
	sum := sha256.Sum256(processed.Full)
	base := "images/" + purpose + "/" + hex.EncodeToString(sum[:16])
	fullKey, thumbKey := base+".jpg", base+"-thumb.jpg"
	if err := u.store.Put(ctx, thumbKey, "image/jpeg", processed.Thumbnail); err != nil {
		return nil, errors.Join(domain.ErrImageStorage, err)
	}
	// The full image is written last: once its URL is reachable, so is the
	// thumbnail derived from it.
	if err := u.store.Put(ctx, fullKey, "image/jpeg", processed.Full); err != nil {
		return nil, errors.Join(domain.ErrImageStorage, err)
	}
	return &model.UploadedImage{
		URL: u.store.PublicURL(fullKey), ThumbnailURL: u.store.PublicURL(thumbKey),
		Width: processed.Width, Height: processed.Height,
	}, nil
}

// LegacyImageBackfill reports one migration pass.
type LegacyImageBackfill struct {
	Images    int   // distinct inline images moved to storage
	Documents int64 // documents rewritten
	Failed    int   // inline values that could not be decoded; left in place
}

// BackfillInlineImages moves every base64 data URL still stored in documents
// to storage and replaces it with the stored reference. It is idempotent and
// safe to run on several instances at once: keys are content hashes and each
// replacement only matches the inline value it replaces.
func (u *ImageUsecase) BackfillInlineImages(ctx context.Context, batch int) (LegacyImageBackfill, error) {
	var result LegacyImageBackfill
	if u.legacy == nil {
		return result, nil
	}
	if batch <= 0 {
		batch = 20
	}
	failed := map[string]bool{}
	for {
		if err := ctx.Err(); err != nil {
			return result, err
		}
		inline, err := u.legacy.NextInlineImages(ctx, batch, failed)
		if err != nil {
			return result, fmt.Errorf("find inline images: %w", err)
		}
		if len(inline) == 0 {
			return result, nil
		}
		for _, value := range inline {
			uploaded, err := u.storeInline(ctx, value)
			if errors.Is(err, domain.ErrInvalidImage) || errors.Is(err, domain.ErrImageTooLarge) {
				failed[value] = true
				result.Failed++
				slog.WarnContext(ctx, "inline image could not be migrated; left in place",
					"bytes", len(value), "error", err)
				continue
			}
			if err != nil {
				return result, err
			}
			changed, err := u.legacy.ReplaceInlineImage(ctx, value, uploaded.URL)
			if err != nil {
				return result, fmt.Errorf("replace inline image: %w", err)
			}
			result.Images++
			result.Documents += changed
		}
	}
}

func (u *ImageUsecase) storeInline(ctx context.Context, value string) (*model.UploadedImage, error) {
	data, err := decodeDataURL(value)
	if err != nil {
		return nil, err
	}
	processed, err := u.processor.Normalize(data)
	if err != nil {
		return nil, err
	}
	return u.put(ctx, "legacy", processed)
}

// decodeDataURL reads a base64 "data:<type>;base64,<payload>" value.
func decodeDataURL(value string) ([]byte, error) {
	header, payload, ok := strings.Cut(strings.TrimSpace(value), ",")
	if !ok || !strings.HasPrefix(header, "data:") || !strings.HasSuffix(header, ";base64") {
		return nil, domain.ErrInvalidImage
	}
	data, err := base64.StdEncoding.DecodeString(payload)
	if err != nil {
		return nil, domain.ErrInvalidImage
	}
	return data, nil
}

// checkImageReference validates a stored image reference. An inline data
// URL is accepted only when it is already stored (kept), so an edit made
// before the backfill does not fail; any new inline value is refused.
func checkImageReference(value string, kept map[string]bool) error {
	if model.IsInlineImage(value) {
		if kept[value] {
			return nil
		}
		return domain.ErrInlineImage
	}
	if !model.ValidImageReference(value) {
		return domain.ErrInvalidImage
	}
	return nil
}

// reviewPhotoName is the file name put gives a full-size image.
var reviewPhotoName = regexp.MustCompile(`^[0-9a-f]{32}\.jpg$`)

// ReviewPhotoKey returns the storage key of a review photo URL this store
// issued, and false for anything else: other hosts, other purposes,
// thumbnails and paths that try to leave the folder.
func (u *ImageUsecase) ReviewPhotoKey(url string) (string, bool) {
	prefix := u.store.PublicURL("images/" + model.ImagePurposeReview + "/")
	name, ok := strings.CutPrefix(url, prefix)
	if !ok || !reviewPhotoName.MatchString(name) {
		return "", false
	}
	return "images/" + model.ImagePurposeReview + "/" + name, true
}

// DeleteReviewPhotos removes the photos' files and thumbnails. It is best
// effort: a failure is logged and leaves an unreferenced file behind.
func (u *ImageUsecase) DeleteReviewPhotos(ctx context.Context, urls []string) {
	for _, url := range urls {
		key, ok := u.ReviewPhotoKey(url)
		if !ok {
			continue
		}
		for _, target := range []string{model.ThumbnailURLFor(key), key} {
			if err := u.store.Delete(ctx, target); err != nil {
				slog.WarnContext(ctx, "review photo could not be deleted", "key", target, "error", err)
			}
		}
	}
}
