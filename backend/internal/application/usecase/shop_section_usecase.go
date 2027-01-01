package usecase

import (
	"context"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type productsByID interface {
	FindByIDs(ctx context.Context, ids []model.ID) ([]model.Product, error)
}

type shopResolver interface {
	Resolve(ctx context.Context, key string) (*model.SellerProfile, error)
}

// ShopSectionUsecase keeps the products a shop features and its own sections.
type ShopSectionUsecase struct {
	sections domain.ShopSectionRepository
	// stored reads the shop's products as they are, hidden ones included;
	// shown reads what shoppers may see, with its flash sales.
	stored   productsByID
	shown    productsByID
	profiles shopResolver
}

func NewShopSectionUsecase(
	sections domain.ShopSectionRepository, stored, shown productsByID, profiles shopResolver,
) *ShopSectionUsecase {
	return &ShopSectionUsecase{sections: sections, stored: stored, shown: shown, profiles: profiles}
}

// Mine is what the shop edits. Products deleted since are left out, hidden
// ones stay: they may be shown again.
func (u *ShopSectionUsecase) Mine(ctx context.Context, sellerID model.ID) (*model.MyShopSections, error) {
	saved, err := u.sections.Get(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	return u.withProducts(ctx, sellerID, saved)
}

// Save replaces the arrangement. Ids that are not the shop's products are
// left out, since one may have been deleted while the seller was choosing.
func (u *ShopSectionUsecase) Save(
	ctx context.Context, sellerID model.ID, sections model.ShopSections,
) (*model.MyShopSections, error) {
	clean, ok := sections.Clean()
	if !ok {
		return nil, domain.ErrInvalidShopSections
	}
	mine, err := u.withProducts(ctx, sellerID, clean)
	if err != nil {
		return nil, err
	}
	if err := u.sections.Save(ctx, sellerID, mine.ShopSections); err != nil {
		return nil, err
	}
	return mine, nil
}

func (u *ShopSectionUsecase) withProducts(
	ctx context.Context, sellerID model.ID, sections model.ShopSections,
) (*model.MyShopSections, error) {
	cards, err := cardsOf(ctx, u.stored, sellerID, sections.ProductIDs())
	if err != nil {
		return nil, err
	}
	mine := &model.MyShopSections{Products: []model.ProductCard{}}
	mine.ShopSections = sections.Only(func(id model.ID) bool { _, own := cards[id]; return own })
	for _, id := range mine.ProductIDs() {
		mine.Products = append(mine.Products, cards[id])
	}
	return mine, nil
}

// OfShop is the top of a shop's page; sections with nothing to show are left
// out.
func (u *ShopSectionUsecase) OfShop(ctx context.Context, key string) (*model.ShopSectionsView, error) {
	profile, err := u.profiles.Resolve(ctx, key)
	if err != nil {
		return nil, err
	}
	saved, err := u.sections.Get(ctx, profile.SellerID)
	if err != nil {
		return nil, err
	}
	cards, err := cardsOf(ctx, u.shown, profile.SellerID, saved.ProductIDs())
	if err != nil {
		return nil, err
	}
	shown := func(ids []model.ID) []model.ProductCard {
		result := make([]model.ProductCard, 0, len(ids))
		for _, id := range ids {
			if card, ok := cards[id]; ok {
				result = append(result, card)
			}
		}
		return result
	}
	view := &model.ShopSectionsView{Featured: shown(saved.Featured), Sections: []model.ShopSectionCards{}}
	for _, section := range saved.Sections {
		if products := shown(section.ProductIDs); len(products) > 0 {
			view.Sections = append(view.Sections, model.ShopSectionCards{Name: section.Name, Products: products})
		}
	}
	return view, nil
}

// cardsOf reads the seller's products among ids in one query.
func cardsOf(
	ctx context.Context, source productsByID, sellerID model.ID, ids []model.ID,
) (map[model.ID]model.ProductCard, error) {
	cards := make(map[model.ID]model.ProductCard, len(ids))
	if len(ids) == 0 {
		return cards, nil
	}
	products, err := source.FindByIDs(ctx, ids)
	if err != nil {
		return nil, err
	}
	for _, product := range products {
		if product.SellerID == sellerID {
			cards[product.ID] = product.Card()
		}
	}
	return cards, nil
}
