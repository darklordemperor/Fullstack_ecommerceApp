package usecase

import (
	"context"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

const shopNewsWindow = 7 * 24 * time.Hour

type shopNewsProfiles interface {
	MyProfile(ctx context.Context, sellerID model.ID) (*model.SellerProfileView, error)
	Resolve(ctx context.Context, key string) (*model.SellerProfile, error)
}

type shopNewsProducts interface {
	FindByID(ctx context.Context, id model.ID) (*model.Product, error)
}

// ShopNewsUsecase lets a shop tell its followers something, a few times a
// week at most.
type ShopNewsUsecase struct {
	news     domain.ShopNewsRepository
	profiles shopNewsProfiles
	products shopNewsProducts
	outbox   domain.NotificationOutboxRepository
	tx       domain.TransactionManager
	now      func() time.Time
}

func NewShopNewsUsecase(
	news domain.ShopNewsRepository,
	profiles shopNewsProfiles,
	products shopNewsProducts,
	outbox domain.NotificationOutboxRepository,
	tx domain.TransactionManager,
) *ShopNewsUsecase {
	return &ShopNewsUsecase{
		news: news, profiles: profiles, products: products, outbox: outbox, tx: tx,
		now: func() time.Time { return time.Now().UTC() },
	}
}

// Send stores the news and queues it for the shop's followers.
func (u *ShopNewsUsecase) Send(
	ctx context.Context, sellerID model.ID, req model.ShopNewsRequest,
) (*model.ShopNews, error) {
	req = req.Normalized()
	if !req.Valid() {
		return nil, domain.ErrInvalidShopNews
	}
	profile, err := u.profiles.MyProfile(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	news := &model.ShopNews{
		ID: model.NewID(), SellerID: sellerID, SellerName: profile.ShopName, Text: req.Text, CreatedAt: u.now(),
	}
	data := map[string]string{"seller_id": sellerID.Hex(), "news_id": news.ID.Hex(), "shop": news.SellerName}
	if req.ProductID != "" {
		id, err := model.IDFromHex(req.ProductID)
		if err != nil {
			return nil, domain.ErrProductNotOwned
		}
		product, err := u.products.FindByID(ctx, id)
		if err != nil {
			return nil, err
		}
		if product == nil || product.Hidden || product.SellerID != sellerID {
			return nil, domain.ErrProductNotOwned
		}
		news.ProductID, data["product_id"] = &id, id.Hex()
	}
	err = u.tx.WithinTransaction(ctx, func(ctx context.Context) error {
		if err := u.news.Lock(ctx, sellerID); err != nil {
			return err
		}
		sent, err := u.news.CountSince(ctx, sellerID, news.CreatedAt.Add(-shopNewsWindow))
		if err != nil {
			return err
		}
		if sent >= model.ShopNewsPerWeek {
			return domain.ErrShopNewsLimit
		}
		if err := u.news.Create(ctx, news); err != nil {
			return err
		}
		return u.outbox.Enqueue(ctx, &model.NotificationOutboxEvent{
			EventKey: "shop_news:" + news.ID.Hex(), SellerID: sellerID, Type: model.NotificationTypeShopNews,
			Title: "News from " + news.SellerName, Body: news.Text, Data: data,
		})
	})
	if err != nil {
		return nil, err
	}
	return news, nil
}

// Mine lists the shop's latest news and how many more it can send now.
func (u *ShopNewsUsecase) Mine(ctx context.Context, sellerID model.ID) (*model.ShopNewsOverview, error) {
	items, err := u.news.Latest(ctx, sellerID, model.ShopNewsShown)
	if err != nil {
		return nil, err
	}
	sent, err := u.news.CountSince(ctx, sellerID, u.now().Add(-shopNewsWindow))
	if err != nil {
		return nil, err
	}
	return &model.ShopNewsOverview{Items: items, LeftThisWeek: max(0, model.ShopNewsPerWeek-sent)}, nil
}

// OfShop lists the latest news on a shop's page.
func (u *ShopNewsUsecase) OfShop(ctx context.Context, key string) ([]model.ShopNews, error) {
	profile, err := u.profiles.Resolve(ctx, key)
	if err != nil {
		return nil, err
	}
	return u.news.Latest(ctx, profile.SellerID, model.ShopNewsShown)
}

// Remove takes the shop's own news back, out of its followers' inboxes too.
func (u *ShopNewsUsecase) Remove(ctx context.Context, sellerID, id model.ID) error {
	news, err := u.news.FindByID(ctx, id)
	if err != nil {
		return err
	}
	if news == nil || news.SellerID != sellerID {
		return domain.ErrNotFound
	}
	removed, err := u.news.Remove(ctx, id, u.now())
	if err != nil {
		return err
	}
	if !removed {
		return domain.ErrNotFound
	}
	return u.news.DeleteNotifications(ctx, id)
}
