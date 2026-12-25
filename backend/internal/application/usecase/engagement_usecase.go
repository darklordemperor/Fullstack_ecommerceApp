package usecase

import (
	"context"
	"strings"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type EngagementUsecase struct {
	engagement domain.EngagementRepository
	products   domain.ProductRepository
	orders     domain.OrderRepository
	users      domain.UserRepository
	tx         domain.TransactionManager
	photos     ReviewPhotoStore
}

// ReviewPhotoStore stores review photos and recognizes the URLs it issued.
type ReviewPhotoStore interface {
	Upload(ctx context.Context, purpose string, data []byte) (*model.UploadedImage, error)
	ReviewPhotoKey(url string) (string, bool)
}

// WithReviewPhotos enables photo upload and attachment; without it a review
// with photos is refused.
func (u *EngagementUsecase) WithReviewPhotos(photos ReviewPhotoStore) *EngagementUsecase {
	u.photos = photos
	return u
}

// UploadReviewPhoto stores a photo for a review of productID. Only a
// customer with a delivered purchase of the product may upload, so the
// endpoint cannot serve as free image hosting.
func (u *EngagementUsecase) UploadReviewPhoto(
	ctx context.Context,
	customerID, productID model.ID,
	data []byte,
) (*model.UploadedImage, error) {
	if u.photos == nil {
		return nil, domain.ErrInvalidReviewPhoto
	}
	if err := u.requireDeliveredPurchase(ctx, customerID, productID); err != nil {
		return nil, err
	}
	return u.photos.Upload(ctx, model.ImagePurposeReview, data)
}

func (u *EngagementUsecase) requireDeliveredPurchase(ctx context.Context, customerID, productID model.ID) error {
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return err
	}
	if product == nil {
		return domain.ErrNotFound
	}
	verified, err := u.orders.HasDeliveredProduct(ctx, customerID, productID)
	if err != nil {
		return err
	}
	if !verified {
		return domain.ErrReviewNotVerified
	}
	return nil
}

// reviewPhotos validates the requested photo URLs: at most MaxReviewPhotos,
// no repeats, each one a review photo this store issued.
func (u *EngagementUsecase) reviewPhotos(urls []string) ([]model.ReviewPhoto, error) {
	photos := make([]model.ReviewPhoto, 0, len(urls))
	if len(urls) == 0 {
		return photos, nil
	}
	if u.photos == nil || len(urls) > model.MaxReviewPhotos {
		return nil, domain.ErrInvalidReviewPhoto
	}
	seen := map[string]bool{}
	for _, url := range urls {
		if _, ok := u.photos.ReviewPhotoKey(url); !ok || seen[url] {
			return nil, domain.ErrInvalidReviewPhoto
		}
		seen[url] = true
		photos = append(photos, model.ReviewPhoto{URL: url, ThumbnailURL: model.ThumbnailURLFor(url)})
	}
	return photos, nil
}

func NewEngagementUsecase(
	engagement domain.EngagementRepository,
	products domain.ProductRepository,
	orders domain.OrderRepository,
	users domain.UserRepository,
	tx domain.TransactionManager,
) *EngagementUsecase {
	return &EngagementUsecase{
		engagement: engagement, products: products, orders: orders, users: users, tx: tx,
	}
}

func (u *EngagementUsecase) AddWishlist(
	ctx context.Context,
	userID, productID model.ID,
) error {
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return err
	}
	if product == nil {
		return domain.ErrNotFound
	}
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		added, err := u.engagement.AddWishlist(txCtx, &model.WishlistEntry{
			UserID: userID, ProductID: productID,
		})
		if err != nil || !added {
			return err
		}
		return u.products.IncrementWishlist(txCtx, productID, 1)
	})
}

func (u *EngagementUsecase) RemoveWishlist(
	ctx context.Context,
	userID, productID model.ID,
) error {
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		removed, err := u.engagement.RemoveWishlist(txCtx, userID, productID)
		if err != nil || !removed {
			return err
		}
		return u.products.IncrementWishlist(txCtx, productID, -1)
	})
}

func (u *EngagementUsecase) IsWishlisted(
	ctx context.Context,
	userID, productID model.ID,
) (bool, error) {
	return u.engagement.IsWishlisted(ctx, userID, productID)
}

func (u *EngagementUsecase) Wishlist(
	ctx context.Context,
	userID model.ID,
) ([]model.Product, error) {
	ids, err := u.engagement.WishlistProductIDs(ctx, userID, 100)
	if err != nil {
		return nil, err
	}
	return u.products.FindByIDs(ctx, ids)
}

func (u *EngagementUsecase) RecordView(
	ctx context.Context,
	userID, productID model.ID,
) error {
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return err
	}
	if product == nil {
		return domain.ErrNotFound
	}
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		firstView, err := u.engagement.RecordView(txCtx, &model.RecentlyViewedEntry{
			UserID: userID, ProductID: productID,
		})
		if err != nil || !firstView {
			return err
		}
		return u.products.IncrementUniqueViews(txCtx, productID, 1)
	})
}

func (u *EngagementUsecase) RecentlyViewed(
	ctx context.Context,
	userID model.ID,
) ([]model.Product, error) {
	ids, err := u.engagement.RecentProductIDs(ctx, userID, 20)
	if err != nil {
		return nil, err
	}
	return u.products.FindByIDs(ctx, ids)
}

func (u *EngagementUsecase) Reviews(
	ctx context.Context,
	productID model.ID,
	query model.ReviewQuery,
) (*model.ReviewPage, error) {
	return u.engagement.ReviewPage(ctx, productID, query)
}

func (u *EngagementUsecase) ReviewEligibility(
	ctx context.Context,
	customerID, productID model.ID,
) (*model.ReviewEligibility, error) {
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return nil, err
	}
	if product == nil {
		return nil, domain.ErrNotFound
	}
	eligible, err := u.orders.HasDeliveredProduct(ctx, customerID, productID)
	if err != nil {
		return nil, err
	}
	reason := model.ReviewEligibilityDeliveredPurchaseRequired
	if eligible {
		reason = model.ReviewEligibilityEligible
	}
	return &model.ReviewEligibility{
		Eligible: eligible,
		Reason:   reason,
	}, nil
}

func (u *EngagementUsecase) Review(
	ctx context.Context,
	customerID, productID model.ID,
	req model.ReviewRequest,
) error {
	req.Title = strings.TrimSpace(req.Title)
	req.Body = strings.TrimSpace(req.Body)
	if req.Rating < 1 || req.Rating > 5 || len(req.Title) < 3 ||
		len(req.Title) > 120 || len(req.Body) < 10 || len(req.Body) > 2_000 {
		return domain.ErrInvalidProduct
	}
	photos, err := u.reviewPhotos(req.Photos)
	if err != nil {
		return err
	}
	if err := u.requireDeliveredPurchase(ctx, customerID, productID); err != nil {
		return err
	}
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return err
	}
	if product == nil {
		return domain.ErrNotFound
	}
	user, err := u.users.FindByID(ctx, customerID)
	if err != nil {
		return err
	}
	if user == nil {
		return domain.ErrNotFound
	}
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		if err := u.engagement.UpsertReview(txCtx, &model.Review{
			ProductID: productID, CustomerID: customerID, SellerID: product.SellerID,
			CustomerName: strings.TrimSpace(user.Name + " " + user.Lastname),
			Rating:       req.Rating, Title: req.Title, Body: req.Body, VerifiedPurchase: true,
			Photos: photos,
		}); err != nil {
			return err
		}
		summary, err := u.engagement.ReviewSummary(txCtx, productID)
		if err != nil {
			return err
		}
		return u.products.UpdateRating(txCtx, productID, summary)
	})
}
