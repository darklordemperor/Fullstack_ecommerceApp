package usecase

import (
	"context"
	"errors"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type imageProcessorFake struct{}

func (imageProcessorFake) Normalize(data []byte) (*model.ProcessedImage, error) {
	if string(data) == "broken" {
		return nil, domain.ErrInvalidImage
	}
	return &model.ProcessedImage{
		Full: append([]byte("full:"), data...), Thumbnail: append([]byte("thumb:"), data...),
		Width: 800, Height: 600,
	}, nil
}

type imageStoreFake struct {
	files   map[string][]byte
	deleted []string
	err     error
}

func (f *imageStoreFake) Put(_ context.Context, key, contentType string, data []byte) error {
	if f.err != nil {
		return f.err
	}
	if contentType != "image/jpeg" {
		return errors.New("unexpected content type " + contentType)
	}
	if f.files == nil {
		f.files = map[string][]byte{}
	}
	f.files[key] = data
	return nil
}

func (f *imageStoreFake) Delete(_ context.Context, key string) error {
	f.deleted = append(f.deleted, key)
	delete(f.files, key)
	return nil
}

func (*imageStoreFake) PublicURL(key string) string { return "/media/" + key }

type profileImageFake struct {
	urls map[model.ID]string
}

func (f *profileImageFake) SetProfileImage(_ context.Context, id model.ID, url string) error {
	if f.urls == nil {
		f.urls = map[model.ID]string{}
	}
	f.urls[id] = url
	return nil
}

// legacyImagesFake models stored references: each entry is one document
// field holding an image reference.
type legacyImagesFake struct {
	fields []string
}

func (f *legacyImagesFake) NextInlineImages(_ context.Context, limit int, skip map[string]bool) ([]string, error) {
	seen := map[string]bool{}
	var found []string
	for _, value := range f.fields {
		if model.IsInlineImage(value) && !skip[value] && !seen[value] {
			seen[value] = true
			found = append(found, value)
			if len(found) == limit {
				break
			}
		}
	}
	return found, nil
}

func (f *legacyImagesFake) ReplaceInlineImage(_ context.Context, inline, url string) (int64, error) {
	var changed int64
	for i, value := range f.fields {
		if value == inline {
			f.fields[i] = url
			changed++
		}
	}
	return changed, nil
}

func TestUploadStoresDisplayAndThumbnailUnderContentKeys(t *testing.T) {
	store := &imageStoreFake{}
	uc := NewImageUsecase(imageProcessorFake{}, store, &profileImageFake{})

	first, err := uc.Upload(context.Background(), model.ImagePurposeProduct, []byte("lamp"))
	if err != nil {
		t.Fatalf("upload: %v", err)
	}
	if !strings.HasPrefix(first.URL, "/media/images/product/") || !strings.HasSuffix(first.URL, ".jpg") ||
		first.ThumbnailURL != strings.TrimSuffix(first.URL, ".jpg")+"-thumb.jpg" {
		t.Fatalf("unexpected references: %+v", first)
	}
	if first.Width != 800 || first.Height != 600 || len(store.files) != 2 {
		t.Fatalf("expected two stored files and the display size, got %+v files=%d", first, len(store.files))
	}
	again, err := uc.Upload(context.Background(), model.ImagePurposeProduct, []byte("lamp"))
	if err != nil || again.URL != first.URL || len(store.files) != 2 {
		t.Fatalf("the same picture should share one file: %+v err=%v files=%d", again, err, len(store.files))
	}
}

func TestUploadRejectsUnknownPurposesAndBadImages(t *testing.T) {
	store := &imageStoreFake{}
	uc := NewImageUsecase(imageProcessorFake{}, store, &profileImageFake{})
	if _, err := uc.Upload(context.Background(), "banner", []byte("x")); !errors.Is(err, domain.ErrInvalidImage) {
		t.Fatalf("expected ErrInvalidImage for an unknown purpose, got %v", err)
	}
	if _, err := uc.Upload(context.Background(), model.ImagePurposeProduct, []byte("broken")); !errors.Is(err, domain.ErrInvalidImage) {
		t.Fatalf("expected ErrInvalidImage, got %v", err)
	}
	if len(store.files) != 0 {
		t.Fatal("rejected uploads must not be stored")
	}
	store.err = errors.New("bucket down")
	if _, err := uc.Upload(context.Background(), model.ImagePurposeProduct, []byte("lamp")); !errors.Is(err, domain.ErrImageStorage) {
		t.Fatalf("expected ErrImageStorage, got %v", err)
	}
}

func TestUploadProfileImageSetsTheUsersPhoto(t *testing.T) {
	profiles := &profileImageFake{}
	uc := NewImageUsecase(imageProcessorFake{}, &imageStoreFake{}, profiles)
	userID := model.NewID()

	uploaded, err := uc.UploadProfileImage(context.Background(), userID, []byte("face"))
	if err != nil {
		t.Fatalf("upload profile image: %v", err)
	}
	if !strings.HasPrefix(uploaded.URL, "/media/images/profile/") || profiles.urls[userID] != uploaded.URL {
		t.Fatalf("profile image not stored: %+v %v", uploaded, profiles.urls)
	}
}

func TestBackfillMovesInlineImagesAndLeavesUndecodableOnes(t *testing.T) {
	lamp := "data:image/jpeg;base64,bGFtcA=="   // "lamp"
	broken := "data:image/jpeg;base64,YnJva2Vu" // "broken": the processor refuses it
	notBase64 := "data:image/jpeg,raw"
	legacy := &legacyImagesFake{fields: []string{
		lamp, "https://example.test/kept.jpg", lamp, broken, lamp, notBase64,
	}}
	uc := NewImageUsecase(imageProcessorFake{}, &imageStoreFake{}, &profileImageFake{}).
		WithLegacyImages(legacy)

	result, err := uc.BackfillInlineImages(context.Background(), 1)
	if err != nil {
		t.Fatalf("backfill: %v", err)
	}
	if result.Images != 1 || result.Documents != 3 || result.Failed != 2 {
		t.Fatalf("unexpected result %+v", result)
	}
	moved := legacy.fields[0]
	if !strings.HasPrefix(moved, "/media/images/legacy/") || legacy.fields[2] != moved || legacy.fields[4] != moved {
		t.Fatalf("every copy should point to the stored file: %v", legacy.fields)
	}
	if legacy.fields[1] != "https://example.test/kept.jpg" || legacy.fields[3] != broken || legacy.fields[5] != notBase64 {
		t.Fatalf("other references must stay untouched: %v", legacy.fields)
	}

	again, err := uc.BackfillInlineImages(context.Background(), 1)
	if err != nil || again.Images != 0 || again.Documents != 0 {
		t.Fatalf("a second pass should only report the undecodable values: %+v %v", again, err)
	}
}

func TestProductImagesMustBeUploadedReferences(t *testing.T) {
	sellerID := model.NewID()
	productID := model.NewID()
	inline := "data:image/jpeg;base64,bGFtcA=="
	repository := &checkoutProductRepo{products: map[model.ID]*model.Product{
		productID: {ID: productID, SellerID: sellerID, Images: []string{inline}},
	}}
	users := &sellerUserFake{users: map[model.ID]*model.User{
		sellerID: {ID: sellerID, ShopName: "Lamp shop", SellerStatus: "approved"},
	}}
	products := NewProductUsecase(repository, users)
	request := func(images ...string) model.ProductRequest {
		return model.ProductRequest{
			Name: "Lamp", Description: "Desk lamp", Category: "Home",
			Price: 199, Stock: 3, Images: images,
		}
	}
	ctx := context.Background()

	if _, err := products.Create(ctx, sellerID, request(inline)); !errors.Is(err, domain.ErrInlineImage) {
		t.Fatalf("a new product must not carry inline images, got %v", err)
	}
	if _, err := products.Create(ctx, sellerID, request("javascript:alert(1)")); !errors.Is(err, domain.ErrInvalidProduct) {
		t.Fatalf("other schemes are invalid, got %v", err)
	}
	if _, err := products.Create(ctx, sellerID, request("/media/images/product/a.jpg", "https://cdn.example.test/b.jpg")); err != nil {
		t.Fatalf("uploaded references should be accepted: %v", err)
	}
	// The fake repository never applies updates, so only the image check is
	// observed here: resending the stored inline image passes it.
	if _, err := products.Update(ctx, productID, sellerID, request(inline, "/media/images/product/a.jpg")); errors.Is(err, domain.ErrInlineImage) {
		t.Fatalf("an inline image the product already has may be resent: %v", err)
	}
	if _, err := products.Update(ctx, productID, sellerID, request("data:image/png;base64,bmV3")); !errors.Is(err, domain.ErrInlineImage) {
		t.Fatalf("a new inline image must be refused on update, got %v", err)
	}
	if _, err := products.Update(ctx, productID, model.NewID(), request(inline)); !errors.Is(err, domain.ErrInlineImage) {
		t.Fatalf("another seller cannot reuse this product's inline image, got %v", err)
	}
}

func TestProfileImagesMustBeUploadedReferences(t *testing.T) {
	inline := "data:image/jpeg;base64,ZmFjZQ=="
	store := &addressStore{user: &model.User{ID: model.NewID(), ProfileImage: inline, Address: "1 Road"}}
	users := NewUserUsecase(store)
	update := func(image string) error {
		_, err := users.UpdateProfile(context.Background(), store.user.ID, model.UpdateProfileRequest{
			Name: "Ada", ProfileImage: image,
		})
		return err
	}
	if err := update(inline); err != nil {
		t.Fatalf("the stored inline photo may be resent: %v", err)
	}
	if err := update("/media/images/profile/a.jpg"); err != nil {
		t.Fatalf("an uploaded reference should be accepted: %v", err)
	}
	if err := update("data:image/jpeg;base64,bmV3"); !errors.Is(err, domain.ErrInlineImage) {
		t.Fatalf("a new inline photo must be refused, got %v", err)
	}
	if err := update("ftp://example.test/a.jpg"); !errors.Is(err, domain.ErrInvalidImage) {
		t.Fatalf("other schemes are invalid, got %v", err)
	}

	auth := newAuthUsecase(&fakeUserRepo{}, newFakeRefreshRepo())
	_, err := auth.Register(context.Background(), model.RegisterRequest{
		Email: "photo@example.com", Password: "abc12345", ProfileImage: inline,
		AcceptPrivacyPolicy: true, PrivacyPolicyVersion: model.PrivacyPolicyVersion,
	})
	if !errors.Is(err, domain.ErrInlineImage) {
		t.Fatalf("registration must not accept an inline photo, got %v", err)
	}
}
