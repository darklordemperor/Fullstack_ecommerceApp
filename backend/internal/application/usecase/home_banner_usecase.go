package usecase

import (
	"context"
	"slices"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// HomeBannerUsecase reads the banners customers see on the home page.
type HomeBannerUsecase struct {
	banners domain.HomeBannerRepository
	// products are the ones shoppers can open: without hidden ones.
	products domain.ProductRepository
	now      func() time.Time
}

func NewHomeBannerUsecase(banners domain.HomeBannerRepository, products domain.ProductRepository) *HomeBannerUsecase {
	return &HomeBannerUsecase{banners: banners, products: products, now: time.Now}
}

// Showing returns the banners that run now, without those of products that
// are hidden or gone.
func (u *HomeBannerUsecase) Showing(ctx context.Context) ([]model.HomeBanner, error) {
	list, err := u.banners.Get(ctx)
	if err != nil {
		return nil, err
	}
	now := u.now()
	showing := slices.DeleteFunc(list.Items, func(b model.HomeBanner) bool { return !b.ShowsAt(now) })
	found, err := bannerProducts(ctx, u.products, showing)
	if err != nil {
		return nil, err
	}
	return slices.DeleteFunc(showing, func(b model.HomeBanner) bool {
		return b.LinkType == model.BannerLinkProduct && !found[b.LinkValue]
	}), nil
}

// Count adds what one app reports to the banners' totals: each banner once, and
// only ones that run now. Who reports it is not kept anywhere.
func (u *HomeBannerUsecase) Count(ctx context.Context, views model.BannerViews) error {
	if max(len(views.Shown), len(views.Tapped)) > model.MaxHomeBanners {
		return domain.ErrInvalidBanners
	}
	showing, err := u.Showing(ctx)
	if err != nil {
		return err
	}
	running := func(ids []string) []string {
		var known []string
		for _, banner := range showing {
			if slices.Contains(ids, banner.ID) {
				known = append(known, banner.ID)
			}
		}
		return known
	}
	return u.banners.Count(ctx, model.BannerViews{Shown: running(views.Shown), Tapped: running(views.Tapped)})
}

// bannerProducts tells which products the banners open exist in products.
func bannerProducts(
	ctx context.Context, products domain.ProductRepository, banners []model.HomeBanner,
) (map[string]bool, error) {
	var ids []model.ID
	for _, banner := range banners {
		if banner.LinkType != model.BannerLinkProduct {
			continue
		}
		if id, err := model.IDFromHex(banner.LinkValue); err == nil {
			ids = append(ids, id)
		}
	}
	found := map[string]bool{}
	if len(ids) == 0 {
		return found, nil
	}
	known, err := products.FindByIDs(ctx, ids)
	for i := range known {
		found[known[i].ID.Hex()] = true
	}
	return found, err
}

// BannerImages keeps the pictures of banners.
type BannerImages interface {
	Upload(ctx context.Context, purpose string, data []byte) (*model.UploadedImage, error)
	IsBannerImage(url string) bool
	DeleteBannerImages(ctx context.Context, urls []string)
}

// WithBanners lets admins change the banners of the home page.
func (u *AdminUsecase) WithBanners(banners domain.HomeBannerRepository, images BannerImages) *AdminUsecase {
	u.banners, u.bannerImages = banners, images
	return u
}

// Banners is the whole list with its totals, planned and past ones included.
func (u *AdminUsecase) Banners(ctx context.Context) (model.HomeBannerList, error) {
	list, err := u.banners.Get(ctx)
	if err != nil {
		return list, err
	}
	list.Totals, err = u.banners.Totals(ctx)
	return list, err
}

// UploadBannerImage stores a picture for a banner that is saved afterwards.
func (u *AdminUsecase) UploadBannerImage(ctx context.Context, data []byte) (*model.UploadedImage, error) {
	return u.bannerImages.Upload(ctx, model.ImagePurposeBanner, data)
}

// SaveBannersAs replaces the whole list, in the order given. Audited.
func (u *AdminUsecase) SaveBannersAs(
	ctx context.Context, actor model.AdminActor, list model.HomeBannerList,
) (*model.HomeBannerList, error) {
	before, err := u.banners.Get(ctx)
	if err != nil {
		return nil, err
	}
	if before.Version != list.Version {
		return nil, domain.ErrBannersChanged
	}
	items, err := u.checkedBanners(ctx, list.Items)
	if err != nil {
		return nil, err
	}
	ids := nameBanners(before.Items, items)
	err = u.auditMutation(
		ctx, actor, "banners.changed", "home_banners", model.ID(""),
		map[string]string{
			"before": bannerTitles(before.Items), "after": bannerTitles(items),
			"version": strconv.FormatInt(before.Version+1, 10),
		},
		func(writeCtx context.Context) error {
			saved, err := u.banners.Save(writeCtx, before.Version, items)
			if err != nil {
				return err
			}
			if !saved {
				return domain.ErrBannersChanged
			}
			return u.banners.KeepTotals(writeCtx, ids)
		},
	)
	if err != nil {
		return nil, err
	}
	u.bannerImages.DeleteBannerImages(ctx, droppedBannerImages(before.Items, items))
	totals, err := u.banners.Totals(ctx)
	if err != nil {
		return nil, err
	}
	return &model.HomeBannerList{Version: before.Version + 1, Items: items, Totals: totals}, nil
}

// nameBanners keeps the id of each banner that was in the list before and gives
// the others a new one, so that no banner inherits another one's totals.
func nameBanners(before, items []model.HomeBanner) []string {
	ids := make([]string, 0, len(items))
	for i := range items {
		known := slices.ContainsFunc(before, func(b model.HomeBanner) bool { return b.ID == items[i].ID })
		if !known || slices.Contains(ids, items[i].ID) {
			items[i].ID = model.NewID().Hex()
		}
		ids = append(ids, items[i].ID)
	}
	return ids
}

func (u *AdminUsecase) checkedBanners(ctx context.Context, items []model.HomeBanner) ([]model.HomeBanner, error) {
	if len(items) > model.MaxHomeBanners {
		return nil, domain.ErrInvalidBanners
	}
	products, err := bannerProducts(ctx, u.products, items)
	if err != nil {
		return nil, err
	}
	checked := make([]model.HomeBanner, 0, len(items))
	for _, item := range items {
		for _, text := range []*string{&item.TitleEN, &item.TitleTH, &item.TextEN, &item.TextTH} {
			*text = strings.Join(strings.Fields(*text), " ")
		}
		if item.TitleEN == "" || item.TitleTH == "" ||
			max(utf8.RuneCountInString(item.TitleEN), utf8.RuneCountInString(item.TitleTH)) > model.HomeBannerMaxTitle ||
			max(utf8.RuneCountInString(item.TextEN), utf8.RuneCountInString(item.TextTH)) > model.HomeBannerMaxText ||
			item.Image != "" && !u.bannerImages.IsBannerImage(item.Image) ||
			item.StartsAt != nil && item.EndsAt != nil && !item.EndsAt.After(*item.StartsAt) {
			return nil, domain.ErrInvalidBanners
		}
		opens, err := u.bannerOpens(ctx, item, products)
		if err != nil {
			return nil, err
		}
		if !opens {
			return nil, domain.ErrInvalidBanners
		}
		checked = append(checked, item)
	}
	return checked, nil
}

// bannerOpens tells whether what the banner links to exists.
func (u *AdminUsecase) bannerOpens(ctx context.Context, item model.HomeBanner, products map[string]bool) (bool, error) {
	switch item.LinkType {
	case model.BannerLinkNone:
		return item.LinkValue == "", nil
	case model.BannerLinkProduct:
		return products[item.LinkValue], nil
	case model.BannerLinkCategory:
		known, err := u.categories.Get(ctx)
		return slices.ContainsFunc(known.Items, func(c model.ProductCategory) bool { return c.Code == item.LinkValue }), err
	case model.BannerLinkShop:
		id, err := model.IDFromHex(item.LinkValue)
		if err != nil {
			return false, nil //nolint:nilerr // not an id, so no shop
		}
		shop, err := u.users.FindByID(ctx, id)
		return shop != nil && !shop.Banned && shop.SellerStatus == "approved", err
	}
	return false, nil
}

func bannerTitles(items []model.HomeBanner) string {
	titles := make([]string, 0, len(items))
	for _, item := range items {
		titles = append(titles, item.TitleEN)
	}
	return strings.Join(titles, ", ")
}

// droppedBannerImages are the pictures only the old list shows.
func droppedBannerImages(before, after []model.HomeBanner) []string {
	var dropped []string
	for _, old := range before {
		if old.Image != "" && !slices.ContainsFunc(after, func(b model.HomeBanner) bool { return b.Image == old.Image }) {
			dropped = append(dropped, old.Image)
		}
	}
	return dropped
}
