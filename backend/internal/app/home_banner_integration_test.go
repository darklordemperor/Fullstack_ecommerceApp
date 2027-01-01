//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestAdminsManageHomeBanners(t *testing.T) {
	server := newIntegrationServer(t)
	admin := login(t, server, testAdminEmail, testPassword)
	seller := login(t, server, testSellerEmail, testPassword)
	lamp := createProduct(t, server, seller.Token, validProduct("Banner lamp", 100)).ID.Hex()
	path := "/api/v1/admin/banners"
	save := func(token string, version int64, items ...model.HomeBanner) apiResponse {
		t.Helper()
		return server.request(t, http.MethodPut, path, token, "", model.HomeBannerList{Version: version, Items: items})
	}
	showing := func() []string {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/banners", "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var banners []model.HomeBanner
		decodeJSON(t, response.Data, &banners)
		titles := []string{}
		for _, banner := range banners {
			titles = append(titles, banner.TitleEN)
		}
		return titles
	}
	if got := showing(); len(got) != 0 {
		t.Fatalf("banners before any: %v", got)
	}

	picture := server.upload(t, path+"/image", admin.Token, testPNG(t, 40, 20))
	requireSuccess(t, picture, http.StatusCreated)
	var image model.UploadedImage
	decodeJSON(t, picture.Data, &image)

	later, earlier := time.Now().Add(time.Hour), time.Now().Add(-time.Hour)
	banner := func(title string, change func(*model.HomeBanner)) model.HomeBanner {
		b := model.HomeBanner{TitleEN: title, TitleTH: "ไทย"}
		change(&b)
		return b
	}
	product := banner("Lamp", func(b *model.HomeBanner) {
		b.Image, b.LinkType, b.LinkValue = image.URL, model.BannerLinkProduct, lamp
	})
	shop := banner("Shop", func(b *model.HomeBanner) {
		b.LinkType, b.LinkValue, b.EndsAt = model.BannerLinkShop, seller.User.ID.Hex(), &later
	})
	planned := banner("Planned", func(b *model.HomeBanner) { b.StartsAt = &later })
	over := banner("Over", func(b *model.HomeBanner) { b.EndsAt = &earlier })

	requireError(t, save(seller.Token, 0, product), http.StatusForbidden, "forbidden")
	for name, bad := range map[string]model.HomeBanner{
		"no Thai title":      {TitleEN: "Sale"},
		"a foreign picture":  banner("Sale", func(b *model.HomeBanner) { b.Image = "https://example.com/a.jpg" }),
		"a link to a site":   banner("Sale", func(b *model.HomeBanner) { b.LinkType, b.LinkValue = "url", "https://example.com" }),
		"an unknown product": banner("Sale", func(b *model.HomeBanner) { b.LinkType, b.LinkValue = "product", model.NewID().Hex() }),
		"an unknown shop":    banner("Sale", func(b *model.HomeBanner) { b.LinkType, b.LinkValue = "shop", admin.User.ID.Hex() }),
		"no such category":   banner("Sale", func(b *model.HomeBanner) { b.LinkType, b.LinkValue = "category", "Nope" }),
		"over before it starts": banner("Sale", func(b *model.HomeBanner) {
			b.StartsAt, b.EndsAt = &later, &earlier
		}),
	} {
		t.Run(name, func(t *testing.T) {
			requireError(t, save(admin.Token, 0, bad), http.StatusBadRequest, "invalid_banners")
		})
	}

	requireSuccess(t, save(admin.Token, 0, shop, planned, product, over), http.StatusOK)
	if got := showing(); len(got) != 2 || got[0] != "Shop" || got[1] != "Lamp" {
		t.Fatalf("showing %v", got)
	}
	requireError(t, save(admin.Token, 0, shop), http.StatusConflict, "banners_changed")
	all := server.request(t, http.MethodGet, path, admin.Token, "", nil)
	requireSuccess(t, all, http.StatusOK)
	var list model.HomeBannerList
	decodeJSON(t, all.Data, &list)
	if list.Version != 1 || len(list.Items) != 4 {
		t.Fatalf("list = %+v", list)
	}

	// A hidden product takes its banner along.
	hide := "/api/v1/seller/products/" + lamp + "/hidden"
	requireSuccess(t, server.request(t, http.MethodPut, hide, seller.Token, "", nil), http.StatusOK)
	if got := showing(); len(got) != 1 || got[0] != "Shop" {
		t.Fatalf("showing %v with the lamp hidden", got)
	}
	// Removing them all also removes the picture's file.
	requireSuccess(t, save(admin.Token, 1), http.StatusOK)
	if got := showing(); len(got) != 0 {
		t.Fatalf("still showing %v", got)
	}
	if got := auditActions(t, server, admin.Token)["banners.changed"]; got != 2 {
		t.Fatalf("banners.changed audit entries = %d, want 2", got)
	}
}
