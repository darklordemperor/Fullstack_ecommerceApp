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

// Thai has no spaces between words. A search that finds nothing is matched
// against the names in the catalog: a typo and words in another order still
// find the product, on every page, and a hidden product's name is never used.
func TestThaiSearchFindsTyposAndWordsInAnyOrder(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	shirt := createProduct(t, server, seller.Token, validProduct("เสื้อยืดสีขาว ผ้าฝ้าย", 100))
	createProduct(t, server, seller.Token, validProduct("เสื้อยืดสีดำ ผ้าฝ้าย", 100))
	secret := createProduct(t, server, seller.Token, validProduct("กระเป๋าเป้หนังแท้", 100))

	search := func(query, more string) model.ProductPage {
		t.Helper()
		response := server.request(t, http.MethodGet,
			"/api/v1/products?sort=relevance&search="+url.QueryEscape(query)+more, "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var page model.ProductPage
		decodeJSON(t, response.Data, &page)
		return page
	}
	for query, want := range map[string]string{
		"เสื้อยึดสีขาว":       "เสื้อยืดสีขาว",
		"ผ้าฝ้ายสีขาว":        "ผ้าฝ้าย สีขาว",
		"สีขาวผ้าฝายเสื้อยืด": "สีขาว ผ้าฝ้าย เสื้อยืด",
	} {
		page := search(query, "")
		if page.CorrectedQuery != want || page.Meta.Total != 1 || page.Items[0].ID != shirt.ID {
			t.Errorf("%s: corrected %q, found %+v", query, page.CorrectedQuery, page.Meta)
		}
	}
	for _, number := range []string{"1", "2"} {
		page := search("เสื่อยืด", "&limit=1&page="+number)
		if page.CorrectedQuery != "เสื้อยืด" || page.Meta.Total != 2 || len(page.Items) != 1 {
			t.Errorf("page %s: corrected %q, %+v", number, page.CorrectedQuery, page.Meta)
		}
	}
	if page := search("ตู้เย็นสองประตู", ""); page.Meta.Total != 0 || page.CorrectedQuery != "" {
		t.Errorf("what no name has stays without results: %+v", page)
	}

	requireSuccess(t, server.request(t, http.MethodPut,
		"/api/v1/seller/products/"+secret.ID.Hex()+"/hidden", seller.Token, "", nil), http.StatusOK)
	if page := search("กระเปาเป้", ""); page.Meta.Total != 0 || page.CorrectedQuery != "" {
		t.Errorf("a hidden product's name was given away: %+v", page)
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
