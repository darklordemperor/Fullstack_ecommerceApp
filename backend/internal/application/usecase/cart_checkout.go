package usecase

import (
	"context"
	"sort"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func (u *CartUsecase) Checkout(
	ctx context.Context,
	userID model.ID,
	selected map[string]bool,
	idempotencyKey string,
	couponCode string,
) (int, *model.Cart, error) {
	return u.CheckoutCoupons(
		ctx,
		userID,
		selected,
		idempotencyKey,
		model.CouponSelection{LegacyCode: couponCode},
		model.ID(""),
		nil,
		0,
	)
}

func (u *CartUsecase) CheckoutCoupons(
	ctx context.Context,
	userID model.ID,
	selected map[string]bool,
	idempotencyKey string,
	couponSelection model.CouponSelection,
	addressID model.ID,
	notes model.OrderNotes,
	points int,
) (int, *model.Cart, error) {
	couponSelection, err := canonicalCouponSelection(couponSelection)
	if err != nil {
		return 0, nil, err
	}
	notes, err = canonicalOrderNotes(notes)
	if err != nil {
		return 0, nil, err
	}
	fingerprint := withPointsFingerprint(withNotesFingerprint(withAddressFingerprint(
		checkoutStackFingerprint(selected, couponSelection), addressID,
	), notes), points)
	if receipt, err := u.replayedCheckout(ctx, userID, idempotencyKey, fingerprint); receipt != nil || err != nil {
		if err != nil {
			return 0, nil, err
		}
		return receipt.OrderCount, receipt.Cart, nil
	}
	giveBack, err := u.cartTurns(ctx, userID, selected)
	if err != nil {
		return 0, nil, err
	}
	defer giveBack()

	var result *model.CheckoutRequest
	err = u.tx.WithinTransactionThen(ctx, func(txCtx context.Context) error {
		user, err := u.users.FindByID(txCtx, userID)
		if err != nil {
			return err
		}
		if user == nil {
			return domain.ErrNotFound
		}
		shipping, err := ShippingAddressFor(user, addressID)
		if err != nil {
			return err
		}

		cart, products, err := u.loadCart(txCtx, userID)
		if err != nil {
			return err
		}
		if len(cart.Items) == 0 {
			return domain.ErrCartEmpty
		}
		checkoutItems, remaining := splitCheckoutItems(cart.Items, selected)
		if len(checkoutItems) == 0 {
			return domain.ErrNoItemsSelected
		}

		checkoutID := model.NewID()
		expiresAt := time.Now().UTC().Add(u.reservationTTL)
		orders, stockReservations, err := u.buildAndReserveOrders(
			txCtx,
			checkoutID,
			user,
			shipping,
			checkoutItems,
			products,
			idempotencyKey,
			expiresAt,
		)
		if err != nil {
			return err
		}
		if err := u.reservations.CreateMany(txCtx, stockReservations); err != nil {
			return err
		}
		if err := u.appendReservedMovements(txCtx, stockReservations); err != nil {
			return err
		}
		if err := u.applyCouponStack(
			txCtx, userID, idempotencyKey, couponSelection, orders,
		); err != nil {
			return err
		}
		if err := u.applyPoints(txCtx, userID, checkoutID, points, orders); err != nil {
			return err
		}
		if err := u.applyShipping(txCtx, orders); err != nil {
			return err
		}
		for i := range orders {
			orders[i].CustomerNote = notes[orders[i].SellerID]
		}
		if err := u.orders.CreateMany(txCtx, orders); err != nil {
			return err
		}
		cart.Items = remaining
		if err := products.refresh(cart); err != nil {
			return err
		}
		if err := u.carts.Save(txCtx, cart); err != nil {
			return err
		}
		result = &model.CheckoutRequest{
			ID:     checkoutID,
			UserID: userID, Key: idempotencyKey, Fingerprint: fingerprint,
			OrderIDs: orderIDs(orders), OrderCount: len(orders),
			TotalSatang: ordersTotalSatang(orders), Cart: cart,
			PaymentStatus: model.PaymentStatusPending,
			ExpiresAt:     expiresAt,
		}
		return u.checkouts.Create(txCtx, result)
	}, giveBack)
	if err != nil {
		if receipt, replayErr := u.replayedCheckout(ctx, userID, idempotencyKey, fingerprint); receipt != nil || replayErr != nil {
			if replayErr != nil {
				return 0, nil, replayErr
			}
			return receipt.OrderCount, receipt.Cart, nil
		}
		return 0, nil, err
	}
	return result.OrderCount, result.Cart, nil
}

// cartTurns waits for the turn of the products about to be checked out. The
// transaction reads the cart again: a change in between only means that it
// may collide with another checkout.
func (u *CartUsecase) cartTurns(
	ctx context.Context,
	userID model.ID,
	selected map[string]bool,
) (func(), error) {
	cart, err := u.carts.Get(ctx, userID)
	if err != nil {
		return nil, err
	}
	items, _ := splitCheckoutItems(cart.Items, selected)
	products := make([]model.ID, len(items))
	for i, item := range items {
		products[i] = item.ProductID
	}
	return u.turns.take(ctx, products)
}

func (u *CartUsecase) BuyNow(
	ctx context.Context,
	userID, productID model.ID,
	variantID string,
	quantity int,
	idempotencyKey string,
	couponCode string,
) (int, error) {
	return u.BuyNowCoupons(
		ctx,
		userID,
		productID,
		variantID,
		quantity,
		idempotencyKey,
		model.CouponSelection{LegacyCode: couponCode},
		model.ID(""),
		"",
		0,
	)
}

func (u *CartUsecase) BuyNowCoupons(
	ctx context.Context,
	userID, productID model.ID,
	variantID string,
	quantity int,
	idempotencyKey string,
	couponSelection model.CouponSelection,
	addressID model.ID,
	note string,
	points int,
) (int, error) {
	couponSelection, err := canonicalCouponSelection(couponSelection)
	if err != nil {
		return 0, err
	}
	// The only shop is known by the product, so the note needs no seller id.
	notes, err := canonicalOrderNotes(model.OrderNotes{"": note})
	if err != nil {
		return 0, err
	}
	fingerprint := withPointsFingerprint(withNotesFingerprint(withAddressFingerprint(
		buyNowStackFingerprint(productID, variantID, quantity, couponSelection),
		addressID,
	), notes), points)
	if receipt, err := u.replayedCheckout(ctx, userID, idempotencyKey, fingerprint); receipt != nil || err != nil {
		if err != nil {
			return 0, err
		}
		return receipt.OrderCount, nil
	}
	giveBack, err := u.turns.take(ctx, []model.ID{productID})
	if err != nil {
		return 0, err
	}
	defer giveBack()

	var result *model.CheckoutRequest
	err = u.tx.WithinTransactionThen(ctx, func(txCtx context.Context) error {
		user, err := u.users.FindByID(txCtx, userID)
		if err != nil {
			return err
		}
		if user == nil {
			return domain.ErrNotFound
		}
		shipping, err := ShippingAddressFor(user, addressID)
		if err != nil {
			return err
		}
		product, err := u.products.FindByID(txCtx, productID)
		if err != nil {
			return err
		}
		if product == nil {
			return domain.ErrNotFound
		}
		item, err := cartItemFromProduct(product, variantID, quantity)
		if err != nil {
			return err
		}
		checkoutID := model.NewID()
		expiresAt := time.Now().UTC().Add(u.reservationTTL)
		reserved, err := u.products.ReserveStock(txCtx, productID, variantID, quantity)
		if err != nil {
			return err
		}
		if !reserved {
			return domain.ErrInsufficientStock
		}
		if err := u.claimFlashSale(txCtx, userID, checkoutID, product, item); err != nil {
			return err
		}
		stockReservations := []model.StockReservation{newStockReservation(
			checkoutID,
			userID,
			product.SellerID,
			productID,
			product.Name,
			variantID,
			quantity,
			expiresAt,
		)}
		if err := u.reservations.CreateMany(txCtx, stockReservations); err != nil {
			return err
		}
		if err := u.appendReservedMovements(txCtx, stockReservations); err != nil {
			return err
		}
		order := newPendingOrder(clientLanguage(ctx), user, shipping, product.SellerID, []model.CartItem{item}, idempotencyKey)
		order.CustomerNote = notes[""]
		orders := []model.Order{order}
		if err := u.applyCouponStack(
			txCtx, userID, idempotencyKey, couponSelection, orders,
		); err != nil {
			return err
		}
		if err := u.applyPoints(txCtx, userID, checkoutID, points, orders); err != nil {
			return err
		}
		if err := u.applyShipping(txCtx, orders); err != nil {
			return err
		}
		if err := u.orders.CreateMany(txCtx, orders); err != nil {
			return err
		}
		result = &model.CheckoutRequest{
			ID:     checkoutID,
			UserID: userID, Key: idempotencyKey, Fingerprint: fingerprint,
			OrderIDs: []model.ID{orders[0].ID}, OrderCount: 1,
			TotalSatang: orders[0].TotalSatang, PaymentStatus: model.PaymentStatusPending,
			ExpiresAt: expiresAt,
		}
		return u.checkouts.Create(txCtx, result)
	}, giveBack)
	if err != nil {
		if receipt, replayErr := u.replayedCheckout(ctx, userID, idempotencyKey, fingerprint); receipt != nil || replayErr != nil {
			if replayErr != nil {
				return 0, replayErr
			}
			return receipt.OrderCount, nil
		}
		return 0, err
	}
	return result.OrderCount, nil
}

func (u *CartUsecase) buildAndReserveOrders(
	ctx context.Context,
	checkoutID model.ID,
	user *model.User,
	shipping model.ShippingAddress,
	items []model.CartItem,
	products cartProducts,
	idempotencyKey string,
	expiresAt time.Time,
) ([]model.Order, []model.StockReservation, error) {
	grouped := map[model.ID][]model.CartItem{}
	reservations := make([]model.StockReservation, 0, len(items))
	for _, item := range items {
		product := products[item.ProductID]
		if product == nil {
			return nil, nil, domain.ErrProductUnavailable
		}
		fresh, err := cartItemFromProduct(product, item.VariantID, item.Quantity)
		if err != nil {
			return nil, nil, err
		}
		reserved, err := u.products.ReserveStock(ctx, product.ID, item.VariantID, item.Quantity)
		if err != nil {
			return nil, nil, err
		}
		if !reserved {
			return nil, nil, domain.ErrInsufficientStock
		}
		if err := u.claimFlashSale(ctx, user.ID, checkoutID, product, fresh); err != nil {
			return nil, nil, err
		}
		reservations = append(reservations, newStockReservation(
			checkoutID,
			user.ID,
			product.SellerID,
			product.ID,
			product.Name,
			item.VariantID,
			item.Quantity,
			expiresAt,
		))
		grouped[product.SellerID] = append(grouped[product.SellerID], fresh)
	}

	bundles, err := bundlesFor(ctx, u.bundles, items)
	if err != nil {
		return nil, nil, err
	}
	orders := make([]model.Order, 0, len(grouped))
	for sellerID, groupedItems := range grouped {
		model.ApplyBundles(groupedItems, bundles)
		orders = append(orders, newPendingOrder(clientLanguage(ctx), user, shipping, sellerID, groupedItems, idempotencyKey))
	}
	sort.Slice(orders, func(i, j int) bool {
		return orders[i].SellerID.Hex() < orders[j].SellerID.Hex()
	})
	return orders, reservations, nil
}

// applyPoints pays part of the orders with the customer's loyalty points.
func (u *CartUsecase) applyPoints(
	ctx context.Context, userID, checkoutID model.ID, points int, orders []model.Order,
) error {
	if points == 0 {
		return nil
	}
	if u.points == nil {
		return domain.ErrPointsUnavailable
	}
	return u.points.Spend(ctx, userID, checkoutID, points, orders)
}

// claimFlashSale takes a sale-priced line's units from its sale inside the
// checkout transaction; more than the sale or the customer's allowance
// allows is refused with ErrFlashSaleLimit.
func (u *CartUsecase) claimFlashSale(
	ctx context.Context,
	userID, checkoutID model.ID,
	product *model.Product,
	item model.CartItem,
) error {
	if item.FlashSaleID.IsZero() || product.FlashSale == nil || u.flashSales == nil {
		return nil
	}
	claimed, err := u.flashSales.Claim(ctx, model.FlashSaleClaim{
		SaleID: item.FlashSaleID, UserID: userID, CheckoutID: checkoutID, Quantity: item.Quantity,
	}, product.FlashSale.PerCustomerLimit, time.Now().UTC())
	if err != nil {
		return err
	}
	if !claimed {
		return domain.ErrFlashSaleLimit
	}
	return nil
}

func newStockReservation(
	checkoutID, userID, sellerID, productID model.ID,
	productName string,
	variantID string,
	quantity int,
	expiresAt time.Time,
) model.StockReservation {
	return model.StockReservation{
		ID: model.NewID(), CheckoutID: checkoutID, UserID: userID,
		SellerID: sellerID, ProductID: productID, ProductName: productName,
		VariantID: variantID, Quantity: quantity,
		Status: model.StockReservationReserved, ExpiresAt: expiresAt,
	}
}

func (u *CartUsecase) appendReservedMovements(
	ctx context.Context,
	reservations []model.StockReservation,
) error {
	if u.movements == nil {
		return nil
	}
	return u.movements.AppendMany(
		ctx,
		inventoryMovements(reservations, model.InventoryMovementReserved, "checkout_started"),
	)
}

func (u *CartUsecase) replayedCheckout(
	ctx context.Context,
	userID model.ID,
	key, fingerprint string,
) (*model.CheckoutRequest, error) {
	request, err := u.checkouts.Find(ctx, userID, key)
	if err != nil || request == nil {
		return request, err
	}
	if request.Fingerprint != fingerprint {
		return nil, domain.ErrIdempotencyConflict
	}
	return request, nil
}

func newPendingOrder(
	language string,
	user *model.User,
	shipping model.ShippingAddress,
	sellerID model.ID,
	items []model.CartItem,
	idempotencyKey string,
) model.Order {
	totalSatang := lineItemsTotalSatang(items)
	sellerName := ""
	if len(items) > 0 {
		sellerName = items[0].SellerName
	}
	return model.Order{
		CustomerID: user.ID, CustomerName: user.Name + " " + user.Lastname,
		SellerID: sellerID, SellerName: sellerName, Items: items,
		SubtotalSatang: totalSatang, Total: satangToBaht(totalSatang), TotalSatang: totalSatang,
		CouponApplications: []model.OrderCouponApplication{},
		Status:             model.OrderStatusPendingPayment, PaymentStatus: model.PaymentStatusPending,
		DeliveryAddress: shipping.Formatted(), ShippingAddress: &shipping,
		ShippingMethod:     "standard",
		ShippingCostSatang: 0, IdempotencyKey: idempotencyKey, Language: language,
	}
}

func splitCheckoutItems(items []model.CartItem, selectedLines map[string]bool) ([]model.CartItem, []model.CartItem) {
	if selectedLines == nil {
		return items, []model.CartItem{}
	}
	selected := make([]model.CartItem, 0, len(selectedLines))
	remaining := make([]model.CartItem, 0, len(items))
	for _, item := range items {
		exact := item.ProductID.Hex() + ":" + item.VariantID
		legacyWildcard := item.ProductID.Hex() + ":*"
		if selectedLines[exact] || selectedLines[legacyWildcard] {
			selected = append(selected, item)
			continue
		}
		remaining = append(remaining, item)
	}
	return selected, remaining
}

func lineItemsTotalSatang(items []model.CartItem) int64 {
	var total int64
	for _, item := range items {
		total += item.LineTotalSatang()
	}
	return total
}

func ordersTotalSatang(orders []model.Order) int64 {
	var total int64
	for _, order := range orders {
		total += order.TotalSatang
	}
	return total
}

func orderIDs(orders []model.Order) []model.ID {
	ids := make([]model.ID, len(orders))
	for i := range orders {
		ids[i] = orders[i].ID
	}
	return ids
}
