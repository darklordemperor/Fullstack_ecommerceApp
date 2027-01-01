package model

import "testing"

func TestApplyBundles(t *testing.T) {
	a, b, c := NewID(), NewID(), NewID()
	item := func(id ID, satang int64, quantity int) CartItem {
		return CartItem{ProductID: id, PriceSatang: satang, Quantity: quantity}
	}
	pair := ProductBundle{ID: NewID(), ProductIDs: []ID{a, b}, DiscountPercent: 10}
	better := ProductBundle{ID: NewID(), ProductIDs: []ID{b, c}, DiscountPercent: 20}
	onSale, many := item(b, 5_000, 1), item(b, 5_000, 3)
	onSale.FlashSaleID, many.QuantityDiscountPercent = NewID(), 5

	for name, test := range map[string]struct {
		items []CartItem
		want  []int64
	}{
		"not complete":         {[]CartItem{item(a, 10_000, 3)}, []int64{0}},
		"one set of several":   {[]CartItem{item(a, 10_000, 3), item(b, 5_000, 1)}, []int64{1_000, 500}},
		"two sets":             {[]CartItem{item(a, 10_000, 2), item(b, 5_000, 2)}, []int64{2_000, 1_000}},
		"rounded per unit":     {[]CartItem{item(a, 9_999, 1), item(b, 5, 1)}, []int64{1_000, 0}},
		"dearest option first": {[]CartItem{item(a, 8_000, 1), item(a, 12_000, 1), item(b, 5_000, 1)}, []int64{0, 1_200, 500}},
		"a unit counts once, the higher percentage wins": {
			[]CartItem{item(a, 10_000, 1), item(b, 5_000, 1), item(c, 1_000, 1)}, []int64{0, 1_000, 200},
		},
		"flash sale":        {[]CartItem{item(a, 10_000, 1), onSale}, []int64{0, 0}},
		"quantity discount": {[]CartItem{item(a, 10_000, 1), many}, []int64{0, 0}},
	} {
		total := ApplyBundles(test.items, []ProductBundle{pair, better, {}})
		var sum int64
		for i, want := range test.want {
			sum += want
			if got := test.items[i].BundleDiscountSatang; got != want {
				t.Errorf("%s: line %d = %d, want %d", name, i, got, want)
			}
		}
		if total != sum {
			t.Errorf("%s: total = %d, want %d", name, total, sum)
		}
	}
	line := CartItem{PriceSatang: 500, Quantity: 3, BundleDiscountSatang: 100}
	if line.LineTotalSatang() != 1_400 {
		t.Errorf("line total = %d", line.LineTotalSatang())
	}
}
