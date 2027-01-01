package model

import (
	"reflect"
	"strings"
	"testing"
)

func TestShopSectionsClean(t *testing.T) {
	a, b := NewID(), NewID()
	got, ok := ShopSections{
		Featured: []ID{a, b, a},
		Sections: []ShopSection{{Name: " ของขวัญ ", ProductIDs: []ID{b, b}}, {Name: "New"}},
	}.Clean()
	want := ShopSections{
		Featured: []ID{a, b},
		Sections: []ShopSection{{Name: "ของขวัญ", ProductIDs: []ID{b}}, {Name: "New", ProductIDs: []ID{}}},
	}
	if !ok || !reflect.DeepEqual(got, want) {
		t.Fatalf("clean = %+v, %v", got, ok)
	}
	many := func(count int) []ID {
		ids := make([]ID, count)
		for i := range ids {
			ids[i] = NewID()
		}
		return ids
	}
	for name, bad := range map[string]ShopSections{
		"no name":           {Sections: []ShopSection{{Name: " "}}},
		"long name":         {Sections: []ShopSection{{Name: strings.Repeat("ก", 41)}}},
		"same name":         {Sections: []ShopSection{{Name: "Gifts"}, {Name: "gifts "}}},
		"too many products": {Sections: []ShopSection{{Name: "Gifts", ProductIDs: many(31)}}},
		"too many featured": {Featured: many(11)},
	} {
		if _, ok := bad.Clean(); ok {
			t.Errorf("%s was accepted", name)
		}
	}
}
