package handler

import (
	"errors"
	"fmt"
	"html/template"
	"log/slog"
	"net/http"
	"net/url"
	"strings"

	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
	"github.com/gin-gonic/gin"
)

type MarketplaceLinkHandler struct {
	products *usecase.ProductUsecase
	sellers  *usecase.SellerProfileUsecase
	config   config.Config

	wishlists *usecase.WishlistShareUsecase
}

func NewMarketplaceLinkHandler(
	products *usecase.ProductUsecase,
	sellers *usecase.SellerProfileUsecase,
	cfg config.Config,
) *MarketplaceLinkHandler {
	return &MarketplaceLinkHandler{
		products: products,
		sellers:  sellers,
		config:   cfg,
	}
}

// WithWishlists adds the page of a shared wishlist.
func (h *MarketplaceLinkHandler) WithWishlists(wishlists *usecase.WishlistShareUsecase) *MarketplaceLinkHandler {
	h.wishlists = wishlists
	return h
}

// WishlistPage leads to a shared wishlist in the app. It names no products
// and no owner, and is never kept, so that a link switched off is gone.
func (h *MarketplaceLinkHandler) WishlistPage(c *gin.Context) {
	code := c.Param("code")
	products, err := h.wishlists.Products(c.Request.Context(), code)
	if errors.Is(err, domain.ErrNotFound) {
		h.renderMissing(c, "Wishlist unavailable")
		return
	}
	if err != nil {
		h.renderInternal(c, "Wishlist temporarily unavailable", err)
		return
	}
	h.renderPage(c, marketplacePage{
		Title:        "A shared wishlist",
		Description:  fmt.Sprintf("Products on it: %d. Open it in the app to see them.", len(products)),
		CanonicalURL: h.canonical("wishlists", code),
		Kind:         "wishlist",
		Private:      true,
	})
}

func (h *MarketplaceLinkHandler) AssetLinks(c *gin.Context) {
	if h.config.AndroidAppID == "" ||
		len(h.config.AndroidSHA256Fingerprints) == 0 {
		c.JSON(http.StatusServiceUnavailable, gin.H{
			"error": "Android App Links are not configured",
		})
		return
	}
	c.Header("Cache-Control", "public, max-age=3600")
	c.JSON(http.StatusOK, []gin.H{{
		"relation": []string{"delegate_permission/common.handle_all_urls"},
		"target": gin.H{
			"namespace":                "android_app",
			"package_name":             h.config.AndroidAppID,
			"sha256_cert_fingerprints": h.config.AndroidSHA256Fingerprints,
		},
	}})
}

func (h *MarketplaceLinkHandler) AppleAssociation(c *gin.Context) {
	if h.config.AppleAppID == "" {
		c.JSON(http.StatusServiceUnavailable, gin.H{
			"error": "iOS Universal Links are not configured",
		})
		return
	}
	c.Header("Content-Type", "application/json")
	c.Header("Cache-Control", "public, max-age=3600")
	c.JSON(http.StatusOK, gin.H{
		"applinks": gin.H{
			"apps": []string{},
			"details": []gin.H{{
				"appIDs": []string{h.config.AppleAppID},
				"components": []gin.H{
					{"/": "/products/*"},
					{"/": "/sellers/*"},
					{"/": "/wishlists/*"},
				},
			}},
		},
	})
}

func (h *MarketplaceLinkHandler) ProductPage(c *gin.Context) {
	id, err := model.IDFromHex(strings.TrimSpace(c.Param("id")))
	if err != nil {
		h.renderMissing(c, "Product unavailable")
		return
	}
	product, err := h.products.Get(c.Request.Context(), id)
	if err != nil {
		if errors.Is(err, domain.ErrNotFound) {
			h.renderMissing(c, "Product unavailable")
			return
		}
		h.renderInternal(c, "Product temporarily unavailable", err)
		return
	}
	image := ""
	if len(product.Images) > 0 &&
		strings.HasPrefix(product.Images[0], "https://") {
		image = product.Images[0]
	}
	h.renderPage(c, marketplacePage{
		Title:        product.Name,
		Description:  product.Description,
		ImageURL:     image,
		CanonicalURL: h.canonical("products", product.ID.Hex()),
		Kind:         "product",
		ShopName:     product.SellerName,
	})
}

func (h *MarketplaceLinkHandler) SellerPage(c *gin.Context) {
	profile, err := h.sellers.Profile(
		c.Request.Context(), c.Param("seller"),
	)
	if err != nil {
		if errors.Is(err, domain.ErrNotFound) {
			h.renderMissing(c, "Seller unavailable")
			return
		}
		h.renderInternal(c, "Seller temporarily unavailable", err)
		return
	}
	description := profile.Description
	if description == "" {
		description = "Browse products from " + profile.ShopName
	}
	h.renderPage(c, marketplacePage{
		Title:        profile.ShopName,
		Description:  description,
		ImageURL:     profile.LogoURL,
		CanonicalURL: h.canonical("sellers", profile.Slug),
		Kind:         "seller",
		ShopName:     profile.ShopName,
	})
}

func (h *MarketplaceLinkHandler) canonical(kind, id string) string {
	base, err := url.Parse(h.config.MarketplaceBaseURL)
	if err != nil {
		return ""
	}
	base.Path = "/" + kind + "/" + url.PathEscape(id)
	base.RawQuery = ""
	base.Fragment = ""
	return base.String()
}

func (h *MarketplaceLinkHandler) renderMissing(
	c *gin.Context,
	title string,
) {
	c.Header("Cache-Control", "no-store")
	c.Header("Content-Type", "text/html; charset=utf-8")
	c.Status(http.StatusNotFound)
	_ = marketplaceHTML.Execute(c.Writer, marketplacePage{
		Title:       title,
		Description: "This listing is no longer available.",
		Missing:     true,
	})
}

func (h *MarketplaceLinkHandler) renderInternal(
	c *gin.Context,
	title string,
	err error,
) {
	requestID := c.GetString("request_id")
	traceID := c.GetString("trace_id")
	slog.ErrorContext(c.Request.Context(),
		"marketplace_share_page_failed",
		"route", c.FullPath(),
		"error", err,
	)
	reference := traceID
	if reference == "" {
		reference = requestID
	}
	c.Header("Cache-Control", "no-store")
	c.Header("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; frame-ancestors 'none'")
	c.Header("X-Content-Type-Options", "nosniff")
	c.Header("Content-Type", "text/html; charset=utf-8")
	c.Status(http.StatusInternalServerError)
	_ = marketplaceHTML.Execute(c.Writer, marketplacePage{
		Title:       title,
		Description: "Please try again. If the problem continues, share the reference below with support.",
		Reference:   reference,
	})
}

func (h *MarketplaceLinkHandler) renderPage(
	c *gin.Context,
	page marketplacePage,
) {
	c.Header("Cache-Control", "public, max-age=300")
	if page.Private {
		c.Header("Cache-Control", "private, no-store")
		c.Header("X-Robots-Tag", "noindex")
	}
	c.Header("Content-Security-Policy", "default-src 'none'; img-src https:; style-src 'unsafe-inline'; base-uri 'none'; frame-ancestors 'none'")
	c.Header("X-Content-Type-Options", "nosniff")
	c.Header("Content-Type", "text/html; charset=utf-8")
	c.Status(http.StatusOK)
	_ = marketplaceHTML.Execute(c.Writer, page)
}

type marketplacePage struct {
	Title        string
	Description  string
	ImageURL     string
	CanonicalURL string
	Kind         string
	ShopName     string
	Reference    string
	Missing      bool
	// Private pages are for those who were given the link: not kept, not indexed.
	Private bool
}

var marketplaceHTML = template.Must(template.New("marketplace").Parse(`<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{{.Title}}</title><meta name="description" content="{{.Description}}">
{{if .CanonicalURL}}<link rel="canonical" href="{{.CanonicalURL}}"><meta property="og:url" content="{{.CanonicalURL}}">{{end}}
<meta property="og:type" content="{{if eq .Kind "product"}}product{{else}}website{{end}}">
<meta property="og:title" content="{{.Title}}"><meta property="og:description" content="{{.Description}}">
{{if .ImageURL}}<meta property="og:image" content="{{.ImageURL}}">{{end}}
<meta name="twitter:card" content="{{if .ImageURL}}summary_large_image{{else}}summary{{end}}">
<style>body{margin:0;font:16px system-ui;background:#f6f7fb;color:#172033}.card{max-width:720px;margin:10vh auto;padding:32px;background:white;border-radius:24px;box-shadow:0 16px 48px #18223818}img{width:112px;height:112px;object-fit:cover;border-radius:20px}a{display:inline-block;margin-top:20px;padding:12px 18px;border-radius:12px;background:#3158d5;color:white;text-decoration:none}.reference{font:13px ui-monospace;color:#667085}</style>
</head><body><main class="card">{{if .ImageURL}}<img src="{{.ImageURL}}" alt="">{{end}}<h1>{{.Title}}</h1><p>{{.Description}}</p>{{if .ShopName}}<p>Sold by {{.ShopName}}</p>{{end}}{{if .Reference}}<p class="reference">Reference: {{.Reference}}</p>{{end}}{{if .CanonicalURL}}<a href="{{.CanonicalURL}}">Open in ShopApp</a>{{end}}</main></body></html>`))
