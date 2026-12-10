//go:build integration

package app_test

import (
	"net/http"
	"net/url"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestCatalogSearchRanksAndCorrects checks relevance order (a term in the
// name before one only in the category or description, a name that starts
// with it first) for English and Thai, and that a misspelled English word
// is corrected when the search finds nothing as typed.
func TestCatalogSearchRanksAndCorrects(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	product := func(name, category, description string) model.Product {
		draft := validProduct(name, 100)
		draft["category"], draft["description"] = category, description
		return createProduct(t, server, seller.Token, draft)
	}
	describedOnly := product("Reading Light", "Home", "A warm lamp for bedside tables")
	categoryOnly := product("Bedside Light", "Lamp", "Soft light")
	nameInside := product("Brass Desk Lamp", "Home", "Brass")
	namePrefix := product("Lamp Shade Linen", "Home", "Linen")
	thaiDescribed := product("ไฟอ่านหนังสือ", "บ้าน", "โคมไฟแสงนุ่ม")
	thaiName := product("โคมไฟตั้งโต๊ะ", "บ้าน", "ทองเหลือง")

	search := func(query string) model.ProductPage {
		t.Helper()
		response := server.request(t, http.MethodGet,
			"/api/v1/products?sort=relevance&search="+url.QueryEscape(query), "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var page model.ProductPage
		decodeJSON(t, response.Data, &page)
		return page
	}
	ids := func(page model.ProductPage) []model.ID {
		out := make([]model.ID, 0, len(page.Items))
		for _, item := range page.Items {
			out = append(out, item.ID)
		}
		return out
	}
	want := []model.ID{namePrefix.ID, nameInside.ID, categoryOnly.ID, describedOnly.ID}
	if got := ids(search("lamp")); !equalIDs(got, want) {
		t.Fatalf("lamp order = %v, want %v", got, want)
	}
	if got := ids(search("โคมไฟ")); !equalIDs(got, []model.ID{thaiName.ID, thaiDescribed.ID}) {
		t.Fatalf("โคมไฟ order = %v, want the name match first", got)
	}

	corrected := search("lmap")
	if corrected.CorrectedQuery != "lamp" || !equalIDs(ids(corrected), want) {
		t.Fatalf("lmap: corrected %q, items %v", corrected.CorrectedQuery, ids(corrected))
	}
	if page := search("xyzzyq"); page.Meta.Total != 0 || page.CorrectedQuery != "" {
		t.Fatalf("nonsense must stay empty and uncorrected: %+v", page)
	}
	if page := search("lamp"); page.CorrectedQuery != "" {
		t.Fatal("a search with results is never corrected")
	}
}

func equalIDs(a, b []model.ID) bool {
	if len(a) != len(b) {
		return false
	}
	for i := range a {
		if a[i] != b[i] {
			return false
		}
	}
	return true
}
