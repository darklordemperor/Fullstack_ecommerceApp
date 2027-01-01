package usecase

import (
	"context"
	"crypto/rand"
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
		purpose != model.ImagePurposeReview && purpose != model.ImagePurposeBanner {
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

// UploadPrivatePhoto stores a photo of a chat or a return (one of
// model.PrivateImagePurposes) under a random name: nobody can work out its
// address, and nothing else shares the file, so it can be deleted with what
// it belongs to.
func (u *ImageUsecase) UploadPrivatePhoto(ctx context.Context, purpose string, data []byte) (*model.ReviewPhoto, error) {
	processed, err := u.processor.Normalize(data)
	if err != nil {
		return nil, err
	}
	name := make([]byte, 16)
	if _, err := rand.Read(name); err != nil {
		return nil, fmt.Errorf("name private photo: %w", err)
	}
	uploaded, err := u.putAs(ctx, purpose, hex.EncodeToString(name), processed)
	if err != nil {
		return nil, err
	}
	return &model.ReviewPhoto{URL: uploaded.URL, ThumbnailURL: uploaded.ThumbnailURL}, nil
}

func (u *ImageUsecase) put(
	ctx context.Context,
	purpose string,
	processed *model.ProcessedImage,
) (*model.UploadedImage, error) {
	sum := sha256.Sum256(processed.Full)
	return u.putAs(ctx, purpose, hex.EncodeToString(sum[:16]), processed)
}

func (u *ImageUsecase) putAs(
	ctx context.Context,
	purpose, name string,
	processed *model.ProcessedImage,
) (*model.UploadedImage, error) {
	base := "images/" + purpose + "/" + name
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
	return u.photoKey(model.ImagePurposeReview, url)
}

func (u *ImageUsecase) photoKey(purpose, url string) (string, bool) {
	folder := "images/" + purpose + "/"
	name, ok := strings.CutPrefix(url, u.store.PublicURL(folder))
	if !ok || !reviewPhotoName.MatchString(name) {
		return "", false
	}
	return folder + name, true
}

// DeleteReviewPhotos removes the photos' files and thumbnails. It is best
// effort: a failure is logged and leaves an unreferenced file behind.
func (u *ImageUsecase) DeleteReviewPhotos(ctx context.Context, urls []string) {
	u.deletePhotos(ctx, model.ImagePurposeReview, urls)
}

// IsBannerImage tells whether the URL is a banner picture of this store.
func (u *ImageUsecase) IsBannerImage(url string) bool {
	_, ok := u.photoKey(model.ImagePurposeBanner, url)
	return ok
}

// DeleteBannerImages removes pictures no banner shows any more, best effort.
func (u *ImageUsecase) DeleteBannerImages(ctx context.Context, urls []string) {
	u.deletePhotos(ctx, model.ImagePurposeBanner, urls)
}

// DeletePrivatePhotos does the same for photos of chats and returns.
func (u *ImageUsecase) DeletePrivatePhotos(ctx context.Context, urls []string) {
	for _, purpose := range model.PrivateImagePurposes {
		u.deletePhotos(ctx, purpose, urls)
	}
}

func (u *ImageUsecase) deletePhotos(ctx context.Context, purpose string, urls []string) {
	for _, url := range urls {
		key, ok := u.photoKey(purpose, url)
		if !ok {
			continue
		}
		for _, target := range []string{model.ThumbnailURLFor(key), key} {
			if err := u.store.Delete(ctx, target); err != nil {
				slog.WarnContext(ctx, "photo could not be deleted", "key", target, "error", err)
			}
		}
	}
}
