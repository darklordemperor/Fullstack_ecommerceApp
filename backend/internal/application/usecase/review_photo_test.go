package usecase

import (
	"context"
	"errors"
	"slices"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

const reviewPhotoURL = "/media/images/review/0123456789abcdef0123456789abcdef.jpg"

func reviewPhotoSetup(verified bool) (*EngagementUsecase, *engagementFake, *imageStoreFake, model.ID, model.ID) {
	customerID, productID := model.NewID(), model.NewID()
	store := &imageStoreFake{}
	engagement := &engagementFake{}
	uc := NewEngagementUsecase(
		engagement,
		&checkoutProductRepo{products: map[model.ID]*model.Product{productID: {ID: productID, Name: "Mug"}}},
		&checkoutOrderRepo{verified: verified},
		&checkoutUserRepo{user: &model.User{ID: customerID, Name: "Ada", Lastname: "Lovelace"}},
		checkoutTx{},
	).WithReviewPhotos(NewImageUsecase(&imageProcessorFake{}, store, &profileImageFake{}))
	return uc, engagement, store, customerID, productID
}

func TestReviewPhotoUploadNeedsADeliveredPurchase(t *testing.T) {
	uc, _, store, customerID, productID := reviewPhotoSetup(false)
	if _, err := uc.UploadReviewPhoto(context.Background(), customerID, productID, []byte("jpeg")); !errors.Is(err, domain.ErrReviewNotVerified) {
		t.Fatalf("upload without a delivered purchase: got %v", err)
	}
	if len(store.files) != 0 {
		t.Fatalf("nothing may be stored, got %v", store.files)
	}
	if _, err := uc.UploadReviewPhoto(context.Background(), customerID, model.NewID(), []byte("jpeg")); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("unknown product: got %v", err)
	}

	uc, _, store, customerID, productID = reviewPhotoSetup(true)
	uploaded, err := uc.UploadReviewPhoto(context.Background(), customerID, productID, []byte("jpeg"))
	if err != nil {
		t.Fatalf("upload: %v", err)
	}
	if !strings.HasPrefix(uploaded.URL, "/media/images/review/") || uploaded.ThumbnailURL != model.ThumbnailURLFor(uploaded.URL) {
		t.Fatalf("unexpected upload %+v", uploaded)
	}
	if len(store.files) != 2 {
		t.Fatalf("photo and thumbnail expected, got %d files", len(store.files))
	}
}

func TestReviewAcceptsOnlyItsOwnUploadedPhotos(t *testing.T) {
	other := strings.Replace(reviewPhotoURL, "0123", "4567", 1)
	third := strings.Replace(reviewPhotoURL, "0123", "89ab", 1)
	tests := []struct {
		name   string
		photos []string
		ok     bool
	}{
		{name: "none", photos: nil, ok: true},
		{name: "three", photos: []string{reviewPhotoURL, other, third}, ok: true},
		{name: "four", photos: []string{reviewPhotoURL, other, third, strings.Replace(reviewPhotoURL, "0123", "cdef", 1)}},
		{name: "repeated", photos: []string{reviewPhotoURL, reviewPhotoURL}},
		{name: "another host", photos: []string{"https://evil.example/images/review/0123456789abcdef0123456789abcdef.jpg"}},
		{name: "thumbnail", photos: []string{model.ThumbnailURLFor(reviewPhotoURL)}},
		{name: "product photo", photos: []string{strings.Replace(reviewPhotoURL, "/review/", "/product/", 1)}},
		{name: "traversal", photos: []string{"/media/images/review/../profile/0123456789abcdef0123456789abcdef.jpg"}},
		{name: "inline", photos: []string{"data:image/png;base64,AAAA"}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			uc, engagement, _, customerID, productID := reviewPhotoSetup(true)
			err := uc.Review(context.Background(), customerID, productID, model.ReviewRequest{
				Rating: 4, Title: "Good mug", Body: "Keeps the coffee hot.", Photos: tt.photos,
			})
			if !tt.ok {
				if !errors.Is(err, domain.ErrInvalidReviewPhoto) {
					t.Fatalf("expected ErrInvalidReviewPhoto, got %v", err)
				}
				return
			}
			if err != nil {
				t.Fatalf("review: %v", err)
			}
			if engagement.review.Photos == nil || len(engagement.review.Photos) != len(tt.photos) {
				t.Fatalf("photos not stored: %+v", engagement.review.Photos)
			}
			for i, photo := range engagement.review.Photos {
				if photo.URL != tt.photos[i] || photo.ThumbnailURL != model.ThumbnailURLFor(tt.photos[i]) {
					t.Fatalf("photo %d: %+v", i, photo)
				}
			}
		})
	}
}

func TestReviewWithPhotosNeedsThePhotoStore(t *testing.T) {
	customerID, productID := model.NewID(), model.NewID()
	uc := NewEngagementUsecase(&engagementFake{},
		&checkoutProductRepo{products: map[model.ID]*model.Product{productID: {ID: productID}}},
		&checkoutOrderRepo{verified: true}, &checkoutUserRepo{user: &model.User{ID: customerID}}, checkoutTx{})
	err := uc.Review(context.Background(), customerID, productID, model.ReviewRequest{
		Rating: 4, Title: "Good mug", Body: "Keeps the coffee hot.", Photos: []string{reviewPhotoURL},
	})
	if !errors.Is(err, domain.ErrInvalidReviewPhoto) {
		t.Fatalf("expected ErrInvalidReviewPhoto, got %v", err)
	}
}

func TestAccountDeletionDeletesOnlyUnsharedReviewPhotos(t *testing.T) {
	shared := strings.Replace(reviewPhotoURL, "0123", "4567", 1)
	user := accountUser(t)
	store := &imageStoreFake{}
	erasure := &erasureFake{photos: []string{reviewPhotoURL, shared}, inUse: map[string]bool{shared: true}}
	uc := NewAccountDeletionUsecase(&accountUsers{user: user}, &deletionOrders{}, &deletionRefunds{}, erasure, &countingTx{}).
		WithReviewPhotoCleanup(NewImageUsecase(&imageProcessorFake{}, store, &profileImageFake{}))

	if err := uc.DeleteAccount(context.Background(), user.ID, "abc12345"); err != nil {
		t.Fatalf("delete account: %v", err)
	}
	key := strings.TrimPrefix(reviewPhotoURL, "/media/")
	slices.Sort(store.deleted)
	want := []string{key, model.ThumbnailURLFor(key)}
	slices.Sort(want)
	if !slices.Equal(store.deleted, want) {
		t.Fatalf("deleted %v, want %v", store.deleted, want)
	}
}
