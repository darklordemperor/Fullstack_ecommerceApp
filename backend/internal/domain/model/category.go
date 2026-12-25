package model

const (
	// ProductCategoryMax is the most categories the shop can have.
	ProductCategoryMax = 30
	// ProductCategoryMaxName counts characters, per language.
	ProductCategoryMaxName = 40
	// ProductCategoryAll is the catalog filter for every category, so no
	// category can use it.
	ProductCategoryAll = "All"
)

// ProductCategory is a category shoppers can filter by. Products store its
// Code, which never changes; the names are what people read.
type ProductCategory struct {
	Code   string `json:"code"`
	NameEN string `json:"name_en"`
	NameTH string `json:"name_th"`
}

// ProductCategoryList holds the categories in the order the app shows them.
// Version grows with every change, so two admins cannot undo each other's.
type ProductCategoryList struct {
	Version int64             `json:"version"`
	Items   []ProductCategory `json:"items"`
}

// DefaultProductCategories is the list until an admin changes it.
func DefaultProductCategories() ProductCategoryList {
	return ProductCategoryList{Items: []ProductCategory{
		{Code: "Electronics", NameEN: "Electronics", NameTH: "อิเล็กทรอนิกส์"},
		{Code: "Fashion", NameEN: "Fashion", NameTH: "แฟชั่น"},
		{Code: "Food", NameEN: "Food", NameTH: "อาหาร"},
		{Code: "Sports", NameEN: "Sports", NameTH: "กีฬา"},
		{Code: "Beauty", NameEN: "Beauty", NameTH: "ความงาม"},
	}}
}
