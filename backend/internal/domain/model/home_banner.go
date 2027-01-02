package model

import "time"

const (
	// MaxHomeBanners is how many banners the list holds, planned ones included.
	MaxHomeBanners = 10
	// HomeBannerMaxTitle and HomeBannerMaxText count characters, per language.
	HomeBannerMaxTitle = 60
	HomeBannerMaxText  = 140
)

// What tapping a banner opens. There are no links out of the app: a banner
// must not be able to send customers to another site.
const (
	BannerLinkNone     = ""
	BannerLinkProduct  = "product"
	BannerLinkShop     = "shop"
	BannerLinkCategory = "category"
)

// HomeBanner is a notice of the marketplace at the top of the app's home page.
type HomeBanner struct {
	// ID is what its totals are counted under; the server gives it on saving.
	ID      string `json:"id,omitempty"`
	TitleEN string `json:"title_en"`
	TitleTH string `json:"title_th"`
	TextEN  string `json:"text_en,omitempty"`
	TextTH  string `json:"text_th,omitempty"`
	// Image is a picture uploaded for banners, or empty.
	Image string `json:"image,omitempty"`
	// LinkValue is the id of the product or shop, or the category's code.
	LinkType  string `json:"link_type,omitempty"`
	LinkValue string `json:"link_value,omitempty"`
	// StartsAt and EndsAt limit when it shows; each may be missing.
	StartsAt *time.Time `json:"starts_at,omitempty"`
	EndsAt   *time.Time `json:"ends_at,omitempty"`
}

// ShowsAt tells whether customers see the banner at now.
func (b HomeBanner) ShowsAt(now time.Time) bool {
	return (b.StartsAt == nil || !now.Before(*b.StartsAt)) && (b.EndsAt == nil || now.Before(*b.EndsAt))
}

// BannerTotals says how often a banner was on customers' screens and how often
// it was tapped. They are only numbers: nobody can tell who it was.
type BannerTotals struct {
	Shown  int64 `json:"shown"`
	Tapped int64 `json:"tapped"`
}

// BannerViews is what one app reports about banners, by their ids.
type BannerViews struct {
	Shown  []string `json:"shown"`
	Tapped []string `json:"tapped"`
}

// HomeBannerList holds the banners in the order the app shows them. Version
// grows with every change, so two admins cannot undo each other's.
type HomeBannerList struct {
	Version int64        `json:"version"`
	Items   []HomeBanner `json:"items"`
	// Totals are for administrators only, by banner id; ignored when saving.
	Totals map[string]BannerTotals `json:"totals,omitempty"`
}
