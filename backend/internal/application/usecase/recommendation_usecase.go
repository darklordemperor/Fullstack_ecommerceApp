package usecase

import (
	"context"
	"slices"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

const (
	relatedLimit         = 10
	recommendationLimit  = 12
	recommendationSeeds  = 20
	recommendationGroups = 3
)

// RecommendationUsecase suggests products from the marketplace's own orders,
// wishlists and viewed products. Nothing leaves the database.
type RecommendationUsecase struct {
	picks      domain.RecommendationRepository
	products   domain.ProductRepository
	engagement domain.EngagementRepository
}

// NewRecommendationUsecase reads products through products, which should be
// the ones priced for shoppers (FlashSaleProducts).
func NewRecommendationUsecase(
	picks domain.RecommendationRepository,
	products domain.ProductRepository,
	engagement domain.EngagementRepository,
) *RecommendationUsecase {
	return &RecommendationUsecase{picks: picks, products: products, engagement: engagement}
}

// Related suggests products for the page of another one.
func (u *RecommendationUsecase) Related(ctx context.Context, productID model.ID) (*model.RelatedProducts, error) {
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return nil, err
	}
	if product == nil {
		return nil, domain.ErrNotFound
	}
	// Twice as many as shown: some may have sold out.
	together, err := u.picks.BoughtTogether(ctx, []model.ID{productID}, 2*relatedLimit)
	if err != nil {
		return nil, err
	}
	bought, err := u.available(ctx, together, "", relatedLimit)
	if err != nil {
		return nil, err
	}
	shown := []model.ID{productID}
	for _, item := range bought {
		shown = append(shown, item.ID)
	}
	similar, err := u.likePrice(ctx, model.CategoryPicks{
		Category: product.Category, Exclude: shown, Limit: relatedLimit,
	}, product.PriceSatang)
	if err != nil {
		return nil, err
	}
	alike, err := u.available(ctx, similar, "", relatedLimit)
	if err != nil {
		return nil, err
	}
	return &model.RelatedProducts{BoughtTogether: bought, Similar: alike}, nil
}

// ForUser suggests products from what the user viewed and wishlisted last;
// none without either. The user's own products are left out.
func (u *RecommendationUsecase) ForUser(ctx context.Context, userID model.ID) ([]model.Product, error) {
	var viewed, wished []model.ID
	if err := inParallel(ctx,
		func(ctx context.Context) (err error) {
			viewed, err = u.engagement.RecentProductIDs(ctx, userID, recommendationSeeds)
			return err
		},
		func(ctx context.Context) (err error) {
			wished, err = u.engagement.WishlistProductIDs(ctx, userID, recommendationSeeds)
			return err
		},
	); err != nil {
		return nil, err
	}
	seeds := slices.Concat(wished, viewed)
	if len(seeds) == 0 {
		return []model.Product{}, nil
	}
	known, err := u.products.FindByIDs(ctx, seeds)
	if err != nil {
		return nil, err
	}

	lists := make([][]model.ID, 1+recommendationGroups)
	reads := []func(context.Context) error{func(ctx context.Context) (err error) {
		lists[0], err = u.picks.BoughtTogether(ctx, seeds, recommendationLimit)
		return err
	}}
	for i, interest := range interestsOf(known, wished) {
		reads = append(reads, func(ctx context.Context) (err error) {
			lists[i+1], err = u.likePrice(ctx, model.CategoryPicks{
				Category: interest.category, Exclude: seeds, NotSeller: userID, Limit: recommendationLimit,
			}, interest.priceSatang)
			return err
		})
	}
	if err := inParallel(ctx, reads...); err != nil {
		return nil, err
	}
	return u.available(ctx, takeTurns(lists), userID, recommendationLimit)
}

type interest struct {
	category    string
	weight      int
	priceSatang int64 // average
}

// interestsOf returns the categories the user looked at most. A wish counts
// twice as much as a view.
func interestsOf(products []model.Product, wished []model.ID) []interest {
	var found []interest
	for _, product := range products {
		weight := 1
		if slices.Contains(wished, product.ID) {
			weight = 2
		}
		i := slices.IndexFunc(found, func(known interest) bool { return known.category == product.Category })
		if i < 0 {
			i = len(found)
			found = append(found, interest{category: product.Category})
		}
		known := &found[i]
		total := known.priceSatang*int64(known.weight) + product.PriceSatang*int64(weight)
		known.weight += weight
		known.priceSatang = total / int64(known.weight)
	}
	slices.SortStableFunc(found, func(a, b interest) int { return b.weight - a.weight })
	return found[:min(len(found), recommendationGroups)]
}

// likePrice prefers products between half and twice the price, then fills up
// with any price.
func (u *RecommendationUsecase) likePrice(
	ctx context.Context,
	picks model.CategoryPicks,
	priceSatang int64,
) ([]model.ID, error) {
	near := picks
	near.MinSatang, near.MaxSatang = priceSatang/2, priceSatang*2
	ids, err := u.picks.InCategory(ctx, near)
	if err != nil || len(ids) >= picks.Limit {
		return ids, err
	}
	picks.Exclude = slices.Concat(picks.Exclude, ids)
	picks.Limit -= len(ids)
	rest, err := u.picks.InCategory(ctx, picks)
	return append(ids, rest...), err
}

// available reads the products in the order of ids and keeps those that can
// be bought, at most limit.
func (u *RecommendationUsecase) available(
	ctx context.Context,
	ids []model.ID,
	notSeller model.ID,
	limit int,
) ([]model.Product, error) {
	if len(ids) == 0 {
		return []model.Product{}, nil
	}
	products, err := u.products.FindByIDs(ctx, ids)
	if err != nil {
		return nil, err
	}
	products = slices.DeleteFunc(products, func(product model.Product) bool {
		return product.Stock < 1 || (!notSeller.IsZero() && product.SellerID == notSeller)
	})
	return products[:min(len(products), limit)], nil
}

// takeTurns takes the first of each list, then the second of each, and so on,
// without repeating any.
func takeTurns(lists [][]model.ID) []model.ID {
	var merged []model.ID
	seen := map[model.ID]bool{}
	for place := 0; ; place++ {
		more := false
		for _, list := range lists {
			if place >= len(list) {
				continue
			}
			more = true
			if id := list[place]; !seen[id] {
				seen[id] = true
				merged = append(merged, id)
			}
		}
		if !more {
			return merged
		}
	}
}
