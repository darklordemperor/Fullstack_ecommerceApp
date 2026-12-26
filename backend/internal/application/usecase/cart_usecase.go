package usecase

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"sort"
	"strconv"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type CartUsecase struct {
	carts          domain.CartRepository
	products       domain.ProductRepository
	users          domain.UserRepository
	orders         domain.OrderRepository
	checkouts      domain.CheckoutRequestRepository
	reservations   domain.StockReservationRepository
	movements      domain.InventoryMovementRepository
	reservationTTL time.Duration
	tx             domain.TransactionManager
	coupons        *CouponUsecase
	shippingRates  domain.ShippingRateReader
	flashSales     flashSaleClaimer
	turns          *productTurns
}

type flashSaleClaimer interface {
	Claim(ctx context.Context, claim model.FlashSaleClaim, perCustomerLimit int, now time.Time) (bool, error)
}

// WithFlashSales claims flash sale units for sale-priced lines at checkout.
// Products must then be read through FlashSaleProducts so lines carry the
// sale.
func (u *CartUsecase) WithFlashSales(sales flashSaleClaimer) *CartUsecase {
	u.flashSales = sales
	return u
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

// WithShippingRates charges each order its shop's delivery fee. Without it
// orders ship free, as before shops could set a fee.
func (u *CartUsecase) WithShippingRates(rates domain.ShippingRateReader) *CartUsecase {
	u.shippingRates = rates
	return u
}

func (u *CartUsecase) WithInventoryMovements(
	movements domain.InventoryMovementRepository,
) *CartUsecase {
	u.movements = movements
	return u
}

func NewCartUsecase(
	carts domain.CartRepository,
	products domain.ProductRepository,
	users domain.UserRepository,
	orders domain.OrderRepository,
	checkouts domain.CheckoutRequestRepository,
	reservations domain.StockReservationRepository,
	reservationTTL time.Duration,
	tx domain.TransactionManager,
	coupons *CouponUsecase,
) *CartUsecase {
	return &CartUsecase{
		carts: carts, products: products, users: users, orders: orders,
		checkouts: checkouts, reservations: reservations,
		reservationTTL: reservationTTL, tx: tx, coupons: coupons,
		turns: newProductTurns(),
	}
}

func (u *CartUsecase) Get(ctx context.Context, userID model.ID) (*model.Cart, error) {
	cart, err := u.carts.Get(ctx, userID)
	if err != nil {
		return nil, err
	}
	cart.Items = normalizeCartItems(cart.Items)
	for i := range cart.Items {
		product, err := u.products.FindByID(ctx, cart.Items[i].ProductID)
		if err != nil {
			return nil, err
		}
		if product != nil {
			item, err := cartItemWithProductDetails(cart.Items[i], product)
			if errors.Is(err, domain.ErrVariantNotFound) || errors.Is(err, domain.ErrVariantRequired) {
				// Sold out or switched off since: the line stays as it was, like
				// one whose product is gone, so the rest of the cart still opens.
				continue
			}
			if err != nil {
				return nil, err
			}
			cart.Items[i] = item
		}
	}
	if err := u.refreshSaved(ctx, cart.SavedItems); err != nil {
		return nil, err
	}
	if err := u.carts.Save(ctx, cart); err != nil {
		return nil, err
	}
	return cart, nil
}

func (u *CartUsecase) Add(
	ctx context.Context,
	userID, productID model.ID,
	variantID string,
	quantity int,
) (*model.Cart, error) {
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return nil, err
	}
	if product == nil {
		return nil, domain.ErrNotFound
	}
	cart, err := u.carts.Get(ctx, userID)
	if err != nil {
		return nil, err
	}
	cart.Items = normalizeCartItems(cart.Items)
	found := false
	for i := range cart.Items {
		if cart.Items[i].ProductID == productID && cart.Items[i].VariantID == variantID {
			cart.Items[i].Quantity += quantity
			if err := ensureRequestedStock(product, variantID, cart.Items[i].Quantity); err != nil {
				return nil, err
			}
			found = true
		}
	}
	if !found {
		item, err := cartItemFromProduct(product, variantID, quantity)
		if err != nil {
			return nil, err
		}
		cart.Items = append(cart.Items, item)
	}
	return u.persist(ctx, cart)
}

func (u *CartUsecase) Update(
	ctx context.Context,
	userID, productID model.ID,
	variantID string,
	quantity int,
) (*model.Cart, error) {
	cart, err := u.carts.Get(ctx, userID)
	if err != nil {
		return nil, err
	}
	cart.Items = normalizeCartItems(cart.Items)
	for i := range cart.Items {
		if cart.Items[i].ProductID == productID && cart.Items[i].VariantID == variantID {
			product, err := u.products.FindByID(ctx, productID)
			if err != nil {
				return nil, err
			}
			if product == nil {
				return nil, domain.ErrProductUnavailable
			}
			if err := ensureRequestedStock(product, variantID, quantity); err != nil {
				return nil, err
			}
			cart.Items[i].Quantity = quantity
			return u.persist(ctx, cart)
		}
	}
	return nil, domain.ErrCartItemNotFound
}

func (u *CartUsecase) Remove(
	ctx context.Context,
	userID, productID model.ID,
	variantID string,
) (*model.Cart, error) {
	cart, err := u.carts.Get(ctx, userID)
	if err != nil {
		return nil, err
	}
	next := make([]model.CartItem, 0, len(cart.Items))
	for _, item := range cart.Items {
		if item.ProductID != productID || item.VariantID != variantID {
			next = append(next, item)
		}
	}
	cart.Items = next
	return u.persist(ctx, cart)
}

func (u *CartUsecase) Clear(ctx context.Context, userID model.ID) (*model.Cart, error) {
	cart, err := u.carts.Get(ctx, userID)
	if err != nil {
		return nil, err
	}
	cart.Items = []model.CartItem{}
	return u.persist(ctx, cart)
}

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
) (int, *model.Cart, error) {
	couponSelection, err := canonicalCouponSelection(couponSelection)
	if err != nil {
		return 0, nil, err
	}
	notes, err = canonicalOrderNotes(notes)
	if err != nil {
		return 0, nil, err
	}
	fingerprint := withNotesFingerprint(withAddressFingerprint(
		checkoutStackFingerprint(selected, couponSelection), addressID,
	), notes)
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

		cart, err := u.carts.Get(txCtx, userID)
		if err != nil {
			return err
		}
		cart.Items = normalizeCartItems(cart.Items)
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
	fingerprint := withNotesFingerprint(withAddressFingerprint(
		buyNowStackFingerprint(productID, variantID, quantity, couponSelection),
		addressID,
	), notes)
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
	idempotencyKey string,
	expiresAt time.Time,
) ([]model.Order, []model.StockReservation, error) {
	grouped := map[model.ID][]model.CartItem{}
	reservations := make([]model.StockReservation, 0, len(items))
	for _, item := range items {
		product, err := u.products.FindByID(ctx, item.ProductID)
		if err != nil {
			return nil, nil, err
		}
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

	orders := make([]model.Order, 0, len(grouped))
	for sellerID, groupedItems := range grouped {
		orders = append(orders, newPendingOrder(clientLanguage(ctx), user, shipping, sellerID, groupedItems, idempotencyKey))
	}
	sort.Slice(orders, func(i, j int) bool {
		return orders[i].SellerID.Hex() < orders[j].SellerID.Hex()
	})
	return orders, reservations, nil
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

func (u *CartUsecase) persist(ctx context.Context, cart *model.Cart) (*model.Cart, error) {
	cart.Items = normalizeCartItems(cart.Items)
	if err := u.carts.Save(ctx, cart); err != nil {
		return nil, err
	}
	return cart, nil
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

func lineItemsTotalSatang(items []model.CartItem) int64 {
	var total int64
	for _, item := range items {
		total += item.PriceSatang * int64(item.Quantity)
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

func cartItemFromProduct(
	product *model.Product,
	variantID string,
	quantity int,
) (model.CartItem, error) {
	return cartItemWithProductDetails(model.CartItem{
		ProductID: product.ID, VariantID: variantID, Quantity: quantity,
	}, product)
}

func cartItemWithProductDetails(item model.CartItem, product *model.Product) (model.CartItem, error) {
	priceSatang, variantSKU, variantName, err := cartItemPrice(product, item.VariantID)
	if err != nil {
		return model.CartItem{}, err
	}
	var flashSaleID model.ID
	var regularSatang int64
	if product.FlashSale != nil {
		flashSaleID = product.FlashSale.ID
		regularSatang, _, _, err = regularItemPrice(product, item.VariantID)
		if err != nil {
			return model.CartItem{}, err
		}
	}
	image := ""
	if len(product.Images) > 0 {
		image = product.Images[0]
	}
	return model.CartItem{
		ProductID: product.ID, VariantID: item.VariantID,
		VariantSKU: variantSKU, VariantName: variantName,
		SellerID: product.SellerID, SellerName: product.SellerName,
		Name: product.Name, Price: satangToBaht(priceSatang), PriceSatang: priceSatang,
		Image: image, Quantity: item.Quantity,
		FlashSaleID: flashSaleID, RegularPriceSatang: regularSatang,
	}, nil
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

func normalizeCartItems(items []model.CartItem) []model.CartItem {
	merged := make([]model.CartItem, 0, len(items))
	indexByLine := make(map[string]int, len(items))
	for _, item := range items {
		lineID := item.ProductID.Hex() + ":" + item.VariantID
		if index, ok := indexByLine[lineID]; ok {
			merged[index].Quantity += item.Quantity
			continue
		}
		indexByLine[lineID] = len(merged)
		merged = append(merged, item)
	}
	return merged
}

func checkoutFingerprint(selected map[string]bool, couponCode string) string {
	return checkoutStackFingerprint(
		selected,
		model.CouponSelection{LegacyCode: couponCode},
	)
}

func checkoutStackFingerprint(
	selected map[string]bool,
	selection model.CouponSelection,
) string {
	selection, _ = canonicalCouponSelection(selection)
	coupons := couponSelectionFingerprint(selection)
	if selected == nil {
		return hashFingerprint("cart:all:" + coupons)
	}
	ids := make([]string, 0, len(selected))
	for line := range selected {
		ids = append(ids, line)
	}
	sort.Strings(ids)
	return hashFingerprint("cart:" + strings.Join(ids, ",") + ":" + coupons)
}

func buyNowStackFingerprint(
	productID model.ID,
	variantID string,
	quantity int,
	selection model.CouponSelection,
) string {
	selection, _ = canonicalCouponSelection(selection)
	return hashFingerprint(
		"buy-now:" + productID.Hex() + ":" + variantID + ":" +
			strconv.Itoa(quantity) + ":" +
			couponSelectionFingerprint(selection),
	)
}

func couponSelectionFingerprint(selection model.CouponSelection) string {
	return "legacy:" + selection.LegacyCode +
		":seller:" + selection.SellerCode +
		":platform:" + selection.PlatformCode
}

func hashFingerprint(value string) string {
	sum := sha256.Sum256([]byte(value))
	return hex.EncodeToString(sum[:])
}

// cartItemPrice is what a line costs now: the regular price, or the flash
// sale price while the product (read through FlashSaleProducts) has one.
func cartItemPrice(product *model.Product, variantID string) (int64, string, string, error) {
	price, sku, name, err := regularItemPrice(product, variantID)
	if err != nil || product.FlashSale == nil {
		return price, sku, name, err
	}
	return model.FlashSalePrice(price, product.FlashSale.DiscountPercent), sku, name, nil
}

func regularItemPrice(product *model.Product, variantID string) (int64, string, string, error) {
	if len(product.Variants) == 0 {
		if variantID != "" {
			return 0, "", "", domain.ErrVariantNotFound
		}
		price, err := productPriceSatang(product)
		return price, "", "", err
	}
	if variantID == "" {
		return 0, "", "", domain.ErrVariantRequired
	}
	for _, variant := range product.Variants {
		if variant.ID != variantID {
			continue
		}
		if !variant.Active || variant.Stock <= 0 {
			return 0, "", "", domain.ErrVariantNotFound
		}
		price := variant.PriceSatang
		if price <= 0 {
			converted, err := bahtToSatang(variant.Price)
			if err != nil {
				return 0, "", "", err
			}
			price = converted
		}
		return price, variant.SKU, variant.Name, nil
	}
	return 0, "", "", domain.ErrVariantNotFound
}

func ensureRequestedStock(product *model.Product, variantID string, quantity int) error {
	if quantity < 1 {
		return domain.ErrInsufficientStock
	}
	if len(product.Variants) == 0 {
		if variantID != "" {
			return domain.ErrVariantNotFound
		}
		if product.Stock < quantity {
			return domain.ErrInsufficientStock
		}
		return nil
	}
	if variantID == "" {
		return domain.ErrVariantRequired
	}
	for _, variant := range product.Variants {
		if variant.ID == variantID && variant.Active {
			if variant.Stock < quantity {
				return domain.ErrInsufficientStock
			}
			return nil
		}
	}
	return domain.ErrVariantNotFound
}

func (u *CartUsecase) applyCouponStack(
	ctx context.Context,
	userID model.ID,
	checkoutKey string,
	selection model.CouponSelection,
	orders []model.Order,
) error {
	if selection.LegacyCode == "" &&
		selection.SellerCode == "" &&
		selection.PlatformCode == "" {
		return nil
	}
	if u.coupons == nil {
		return domain.ErrCouponInvalid
	}
	lines := couponLinesFromOrders(orders)
	stack, err := u.coupons.ReserveStack(
		ctx, userID, selection, checkoutKey, lines,
	)
	if err != nil {
		return err
	}
	allocateCouponStackToOrders(orders, stack)
	return nil
}

func allocateOrderDiscount(
	orders []model.Order,
	quote *model.CouponQuote,
) {
	allocateCouponStackToOrders(orders, &model.CouponStackQuote{
		Applications: []model.CouponQuote{*quote},
	})
}

type orderCouponLine struct {
	orderIndex      int
	productID       model.ID
	sellerID        model.ID
	remainingSatang int64
}

func allocateCouponStackToOrders(
	orders []model.Order,
	stack *model.CouponStackQuote,
) {
	lines := make([]orderCouponLine, 0)
	for orderIndex := range orders {
		for _, item := range orders[orderIndex].Items {
			lines = append(lines, orderCouponLine{
				orderIndex:      orderIndex,
				productID:       item.ProductID,
				sellerID:        orders[orderIndex].SellerID,
				remainingSatang: item.PriceSatang * int64(item.Quantity),
			})
		}
	}
	for _, quote := range stack.Applications {
		eligibleIndexes := make([]int, 0, len(lines))
		var eligibleTotal int64
		for index := range lines {
			if !orderCouponLineIsEligible(lines[index], quote) {
				continue
			}
			eligibleIndexes = append(eligibleIndexes, index)
			eligibleTotal += lines[index].remainingSatang
		}
		if eligibleTotal <= 0 {
			continue
		}
		orderDiscounts := make(map[int]int64, len(orders))
		remainingDiscount := quote.DiscountSatang
		remainingEligible := eligibleTotal
		for position, index := range eligibleIndexes {
			discount := remainingDiscount
			if position < len(eligibleIndexes)-1 {
				discount = lines[index].remainingSatang *
					remainingDiscount / remainingEligible
			}
			if discount > lines[index].remainingSatang {
				discount = lines[index].remainingSatang
			}
			lineBalance := lines[index].remainingSatang
			lines[index].remainingSatang -= discount
			remainingDiscount -= discount
			remainingEligible -= lineBalance
			orderDiscounts[lines[index].orderIndex] += discount
		}
		for orderIndex, discount := range orderDiscounts {
			if discount <= 0 {
				continue
			}
			if orders[orderIndex].CouponCode == "" {
				orders[orderIndex].CouponCode = quote.Code
			}
			orders[orderIndex].DiscountSatang += discount
			if quote.FundedBy == model.CouponFundedBySeller {
				orders[orderIndex].SellerDiscountSatang += discount
			} else {
				orders[orderIndex].PlatformDiscountSatang += discount
			}
			orders[orderIndex].CouponApplications = append(
				orders[orderIndex].CouponApplications,
				model.OrderCouponApplication{
					CouponID:       quote.CouponID,
					Code:           quote.Code,
					OwnerType:      quote.OwnerType,
					CouponType:     quote.CouponType,
					FundedBy:       quote.FundedBy,
					StackingGroup:  quote.StackingGroup,
					DiscountSatang: discount,
				},
			)
		}
	}
	for i := range orders {
		orders[i].TotalSatang = orders[i].SubtotalSatang -
			orders[i].DiscountSatang
		orders[i].Total = satangToBaht(orders[i].TotalSatang)
	}
}

func orderCouponLineIsEligible(
	line orderCouponLine,
	quote model.CouponQuote,
) bool {
	if line.remainingSatang <= 0 {
		return false
	}
	if quote.OwnerType == model.CouponOwnerSeller &&
		(quote.OwnerID == nil || line.sellerID != *quote.OwnerID) {
		return false
	}
	if len(quote.ProductIDs) == 0 {
		return true
	}
	for _, productID := range quote.ProductIDs {
		if line.productID == productID {
			return true
		}
	}
	return false
}

func couponLinesFromOrders(orders []model.Order) []model.CouponLine {
	lines := make([]model.CouponLine, 0)
	for _, order := range orders {
		for _, item := range order.Items {
			lines = append(lines, model.CouponLine{
				ProductID:      item.ProductID,
				SellerID:       order.SellerID,
				SubtotalSatang: item.PriceSatang * int64(item.Quantity),
			})
		}
	}
	return lines
}

// withAddressFingerprint adds an explicitly chosen delivery address to a
// checkout fingerprint, so reusing an idempotency key with a different address
// is a conflict instead of a replay. Requests that use the default address
// keep their earlier fingerprint, so receipts stored before address selection
// existed still replay.
func withAddressFingerprint(fingerprint string, addressID model.ID) string {
	if addressID.IsZero() {
		return fingerprint
	}
	return hashFingerprint(fingerprint + ":address:" + addressID.Hex())
}

// applyShipping adds each shop's delivery fee to its order, and refuses the
// checkout when one of the shops is on holiday. Coupons discount
// merchandise only, so the fee is added after them; the free-shipping
// threshold compares the subtotal before discounts.
func (u *CartUsecase) applyShipping(ctx context.Context, orders []model.Order) error {
	rates, err := u.ratesFor(ctx, sellerIDsOf(orders))
	if err != nil {
		return err
	}
	for i := range orders {
		rate := rates[orders[i].SellerID]
		if rate.HolidayUntil != "" {
			return domain.ErrShopOnHoliday
		}
		fee := rate.FeeFor(orders[i].SubtotalSatang)
		orders[i].ShippingCostSatang = fee
		orders[i].TotalSatang += fee
		orders[i].Total = satangToBaht(orders[i].TotalSatang)
	}
	return nil
}

func (u *CartUsecase) ratesFor(ctx context.Context, sellerIDs []model.ID) (map[model.ID]model.ShippingRate, error) {
	if u.shippingRates == nil || len(sellerIDs) == 0 {
		return map[model.ID]model.ShippingRate{}, nil
	}
	rates, err := u.shippingRates.ShippingRates(ctx, sellerIDs)
	if err != nil {
		return nil, fmt.Errorf("load shipping rates: %w", err)
	}
	return rates, nil
}

func sellerIDsOf(orders []model.Order) []model.ID {
	ids := make([]model.ID, 0, len(orders))
	for _, order := range orders {
		ids = append(ids, order.SellerID)
	}
	return ids
}

// QuoteShipping returns the delivery charges a checkout of lines would carry,
// grouped by shop like checkout groups orders.
func (u *CartUsecase) QuoteShipping(
	ctx context.Context,
	lines []model.CouponQuoteLineRequest,
) (*model.ShippingQuote, error) {
	if len(lines) == 0 || len(lines) > 100 {
		return nil, domain.ErrNoItemsSelected
	}
	quotes := map[model.ID]*model.SellerShippingQuote{}
	order := make([]model.ID, 0)
	for _, line := range lines {
		productID, err := model.IDFromHex(strings.TrimSpace(line.ProductID))
		if err != nil || line.Quantity <= 0 {
			return nil, domain.ErrInvalidProduct
		}
		product, err := u.products.FindByID(ctx, productID)
		if err != nil {
			return nil, err
		}
		if product == nil {
			return nil, domain.ErrProductUnavailable
		}
		item, err := cartItemFromProduct(product, strings.TrimSpace(line.VariantID), line.Quantity)
		if err != nil {
			return nil, err
		}
		quote := quotes[product.SellerID]
		if quote == nil {
			quote = &model.SellerShippingQuote{SellerID: product.SellerID, SellerName: product.SellerName}
			quotes[product.SellerID] = quote
			order = append(order, product.SellerID)
		}
		quote.SubtotalSatang += item.PriceSatang * int64(item.Quantity)
	}
	rates, err := u.ratesFor(ctx, order)
	if err != nil {
		return nil, err
	}
	result := &model.ShippingQuote{Sellers: make([]model.SellerShippingQuote, 0, len(order))}
	for _, sellerID := range order {
		quote := quotes[sellerID]
		rate := rates[sellerID]
		quote.ShippingSatang = rate.FeeFor(quote.SubtotalSatang)
		quote.FreeShippingMinSatang = rate.FreeShippingMinSatang
		quote.HolidayUntil = rate.HolidayUntil
		result.ShippingSatang += quote.ShippingSatang
		result.Sellers = append(result.Sellers, *quote)
	}
	return result, nil
}
