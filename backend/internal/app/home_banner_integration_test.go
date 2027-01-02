//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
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

	// The app reports what was seen and tapped. Only numbers are kept, of
	// banners that run, and they stay with the banner when the list changes.
	views := func(token string, body map[string][]string) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/banners/views", token, "", body)
	}
	customer := login(t, server, testCustomerEmail, testPassword)
	shopID, plannedID, lampID := list.Items[0].ID, list.Items[1].ID, list.Items[2].ID
	requireError(t, views("", map[string][]string{"shown": {shopID}}), http.StatusUnauthorized, "unauthorized")
	requireError(t, views(customer.Token, map[string][]string{"shown": make([]string, 11)}), http.StatusBadRequest, "invalid_banners")
	for _, body := range []map[string][]string{
		{"shown": {shopID, shopID, lampID, plannedID, "unknown"}}, {"shown": {shopID}}, {"tapped": {lampID}}, {},
	} {
		requireSuccess(t, views(customer.Token, body), http.StatusOK)
	}
	stored, err := server.database.Collection("home_banner_totals").Find(t.Context(), bson.M{})
	if err != nil {
		t.Fatal(err)
	}
	var documents []bson.M
	if err := stored.All(t.Context(), &documents); err != nil || len(documents) != 2 {
		t.Fatalf("stored totals = %v, %v", documents, err)
	}
	for _, document := range documents {
		for field := range document {
			if field != "_id" && field != "shown" && field != "tapped" {
				t.Errorf("the totals also keep %q", field)
			}
		}
	}
	list.Items[0], list.Items[2] = list.Items[2], list.Items[0]
	list.Items[0].TitleEN = "Lamp again"
	copied := list.Items[2]
	moved := save(admin.Token, 1, list.Items[0], list.Items[2], copied)
	requireSuccess(t, moved, http.StatusOK)
	var after model.HomeBannerList
	decodeJSON(t, moved.Data, &after)
	if after.Items[0].ID != lampID || after.Items[1].ID != shopID || after.Items[2].ID == shopID || len(after.Totals) != 2 ||
		after.Totals[lampID] != (model.BannerTotals{Shown: 1, Tapped: 1}) || after.Totals[shopID] != (model.BannerTotals{Shown: 2}) {
		t.Fatalf("list after moving = %+v", after)
	}

	// A hidden product takes its banner along.
	hide := "/api/v1/seller/products/" + lamp + "/hidden"
	requireSuccess(t, server.request(t, http.MethodPut, hide, seller.Token, "", nil), http.StatusOK)
	if got := showing(); len(got) != 2 || got[0] != "Shop" {
		t.Fatalf("showing %v with the lamp hidden", got)
	}
	// Removing them all also removes the picture's file.
	requireSuccess(t, save(admin.Token, 2), http.StatusOK)
	if got := showing(); len(got) != 0 {
		t.Fatalf("still showing %v", got)
	}
	if got := auditActions(t, server, admin.Token)["banners.changed"]; got != 3 {
		t.Fatalf("banners.changed audit entries = %d, want 3", got)
	}
	// Totals of removed banners are gone too.
	if n, err := server.database.Collection("home_banner_totals").CountDocuments(t.Context(), bson.M{}); err != nil || n != 0 {
		t.Fatalf("%d totals left, %v", n, err)
	}
}
