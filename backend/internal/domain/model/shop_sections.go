package model

import "strings"

const (
	ShopMaxSections          = 10
	ShopSectionNameMaxLength = 40
	ShopSectionMaxProducts   = 30
	ShopMaxFeatured          = 10
)

// ShopSection groups products under a name of the shop's own.
type ShopSection struct {
	Name       string `json:"name"`
	ProductIDs []ID   `json:"product_ids"`
}

// ShopSections is how a shop arranges the top of its page: the products it
// features and its sections, both in the shop's order.
type ShopSections struct {
	Featured []ID          `json:"featured"`
	Sections []ShopSection `json:"sections"`
}

// Clean trims names and keeps a repeated product once; false when a list is
// too long or a section has no name or another one's.
func (s ShopSections) Clean() (ShopSections, bool) {
	clean := ShopSections{Featured: distinctIDs(s.Featured), Sections: make([]ShopSection, 0, len(s.Sections))}
	names := make(map[string]bool, len(s.Sections))
	for _, section := range s.Sections {
		section.Name = strings.TrimSpace(section.Name)
		section.ProductIDs = distinctIDs(section.ProductIDs)
		name := strings.ToLower(section.Name)
		if names[name] || !detailFits(section.Name, ShopSectionNameMaxLength) ||
			len(section.ProductIDs) > ShopSectionMaxProducts {
			return ShopSections{}, false
		}
		names[name] = true
		clean.Sections = append(clean.Sections, section)
	}
	return clean, len(clean.Featured) <= ShopMaxFeatured && len(clean.Sections) <= ShopMaxSections
}

// ProductIDs lists every product named anywhere, once.
func (s ShopSections) ProductIDs() []ID {
	all := append([]ID{}, s.Featured...)
	for _, section := range s.Sections {
		all = append(all, section.ProductIDs...)
	}
	return distinctIDs(all)
}

// Only keeps the products for which keep answers true.
func (s ShopSections) Only(keep func(ID) bool) ShopSections {
	kept := func(ids []ID) []ID {
		result := make([]ID, 0, len(ids))
		for _, id := range ids {
			if keep(id) {
				result = append(result, id)
			}
		}
		return result
	}
	only := ShopSections{Featured: kept(s.Featured), Sections: make([]ShopSection, len(s.Sections))}
	for i, section := range s.Sections {
		only.Sections[i] = ShopSection{Name: section.Name, ProductIDs: kept(section.ProductIDs)}
	}
	return only
}

func distinctIDs(ids []ID) []ID {
	seen := make(map[ID]bool, len(ids))
	result := make([]ID, 0, len(ids))
	for _, id := range ids {
		if !seen[id] {
			seen[id] = true
			result = append(result, id)
		}
	}
	return result
}

// MyShopSections is what the shop edits, with the products it names.
type MyShopSections struct {
	ShopSections
	Products []ProductCard `json:"products"`
}

// ShopSectionCards is one section on the shop's page.
type ShopSectionCards struct {
	Name     string        `json:"name"`
	Products []ProductCard `json:"products"`
}

// ShopSectionsView is the top of a shop's page for shoppers.
type ShopSectionsView struct {
	Featured []ProductCard      `json:"featured"`
	Sections []ShopSectionCards `json:"sections"`
}
