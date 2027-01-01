package usecase

import (
	"context"
	"errors"
	"slices"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestCheckoutReservesStockOnceAndReplaysIdempotently(t *testing.T) {
	userID := model.NewID()
	sellerID := model.NewID()
	productID := model.NewID()
	product := &model.Product{
		ID: productID, SellerID: sellerID, Name: "Keyboard",
		Price: 1200, PriceSatang: 120000, Stock: 3,
	}
	products := &checkoutProductRepo{products: map[model.ID]*model.Product{productID: product}}
	carts := &checkoutCartRepo{cart: &model.Cart{
		ID: model.NewID(), UserID: userID,
		Items: []model.CartItem{{ProductID: productID, Quantity: 2}},
	}}
	orders := &checkoutOrderRepo{}
	checkouts := &checkoutReceiptRepo{items: map[string]*model.CheckoutRequest{}}
	reservations := &stockReservationFake{}
	movements := &inventoryMovementFake{}
	uc := NewCartUsecase(
		carts,
		products,
		&checkoutUserRepo{user: &model.User{ID: userID, Name: "Ada", Address: "Bangkok"}},
		orders,
		checkouts,
		reservations,
		15*time.Minute,
		checkoutTx{},
		nil,
	).WithInventoryMovements(movements)

	const key = "checkout-test-key-0001"
	count, cart, err := uc.Checkout(context.Background(), userID, nil, key, "")
	if err != nil {
		t.Fatalf("checkout failed: %v", err)
	}
	if count != 1 || len(cart.Items) != 0 {
		t.Fatalf("unexpected checkout result: count=%d cart=%+v", count, cart)
	}
	if product.Stock != 1 || len(orders.orders) != 1 {
		t.Fatalf("expected one stock reservation and order, stock=%d orders=%d", product.Stock, len(orders.orders))
	}
	if len(reservations.items) != 1 ||
		reservations.items[0].CheckoutID != checkouts.items[key].ID ||
		reservations.items[0].Quantity != 2 ||
		reservations.items[0].Status != model.StockReservationReserved {
		t.Fatalf("unexpected stock reservation: %#v", reservations.items)
	}
	if len(movements.items) != 1 ||
		movements.items[0].Type != model.InventoryMovementReserved ||
		movements.items[0].Delta != -2 ||
		movements.items[0].SellerID != sellerID ||
		movements.items[0].ProductName != product.Name {
		t.Fatalf("unexpected reserved inventory movement: %#v", movements.items)
	}
	if orders.orders[0].Status != model.OrderStatusPendingPayment ||
		orders.orders[0].PaymentStatus != model.PaymentStatusPending ||
		orders.orders[0].TotalSatang != 240000 {
		t.Fatalf("unexpected order contract: %+v", orders.orders[0])
	}

	replayedCount, _, err := uc.Checkout(context.Background(), userID, nil, key, "")
	if err != nil {
		t.Fatalf("idempotent replay failed: %v", err)
	}
	if replayedCount != 1 || product.Stock != 1 || len(orders.orders) != 1 {
		t.Fatalf("replay duplicated effects: count=%d stock=%d orders=%d", replayedCount, product.Stock, len(orders.orders))
	}
}

func TestCheckoutCouponsReservesSellerThenPlatformAndSnapshotsFunding(
	t *testing.T,
) {
	userID := model.NewID()
	sellerID := model.NewID()
	productID := model.NewID()
	product := &model.Product{
		ID: productID, SellerID: sellerID, Name: "Keyboard",
		PriceSatang: 10000, Stock: 1,
	}
	products := &checkoutProductRepo{
		products: map[model.ID]*model.Product{productID: product},
	}
	carts := &checkoutCartRepo{cart: &model.Cart{
		ID: model.NewID(), UserID: userID,
		Items: []model.CartItem{{ProductID: productID, Quantity: 1}},
	}}
	orders := &checkoutOrderRepo{}
	reservations := &stockReservationFake{}
	checkouts := &checkoutReceiptRepo{
		items: map[string]*model.CheckoutRequest{},
	}
	now := time.Now().UTC()
	sellerOwnerID := sellerID
	couponRepo := &couponFake{coupons: map[string]*model.Coupon{
		"SHOP10": {
			ID: model.NewID(), Code: "SHOP10",
			OwnerType: model.CouponOwnerSeller, OwnerID: &sellerOwnerID,
			CouponType: model.CouponTypeShop, ScopeType: model.CouponScopeAll,
			FundedBy: model.CouponFundedBySeller, StackingGroup: model.CouponStackingGroupSeller,
			Status: model.CouponStatusActive, Active: true,
			DiscountType: model.CouponDiscountPercent, DiscountValue: 10,
			PerUserLimit: 1, StartsAt: now.Add(-time.Hour), EndsAt: now.Add(time.Hour),
		},
		"SAVE10": {
			ID: model.NewID(), Code: "SAVE10",
			OwnerType:  model.CouponOwnerPlatform,
			CouponType: model.CouponTypePlatform, ScopeType: model.CouponScopeAll,
			FundedBy: model.CouponFundedByPlatform, StackingGroup: model.CouponStackingGroupPlatform,
			Status: model.CouponStatusActive, Active: true,
			DiscountType: model.CouponDiscountPercent, DiscountValue: 10,
			PerUserLimit: 1, StartsAt: now.Add(-time.Hour), EndsAt: now.Add(time.Hour),
		},
	}}
	uc := NewCartUsecase(
		carts,
		products,
		&checkoutUserRepo{user: &model.User{
			ID: userID, Name: "Ada", Address: "Bangkok",
		}},
		orders,
		checkouts,
		reservations,
		15*time.Minute,
		checkoutTx{},
		NewCouponUsecase(couponRepo, products),
	)

	count, _, err := uc.CheckoutCoupons(
		context.Background(),
		userID,
		nil,
		"checkout-stack-test-0001",
		model.CouponSelection{
			SellerCode:   "SHOP10",
			PlatformCode: "SAVE10",
		},
		model.ID(""),
		nil, 0,
	)
	if err != nil {
		t.Fatalf("stacked checkout failed: %v", err)
	}
	if count != 1 || len(couponRepo.reservations) != 2 ||
		len(orders.orders) != 1 {
		t.Fatalf(
			"expected one order and two reservations, count=%d reservations=%d orders=%d",
			count,
			len(couponRepo.reservations),
			len(orders.orders),
		)
	}
	order := orders.orders[0]
	if order.SellerDiscountSatang != 1000 ||
		order.PlatformDiscountSatang != 900 ||
		order.TotalSatang != 8100 ||
		len(order.CouponApplications) != 2 {
		t.Fatalf("unexpected stacked order snapshot: %+v", order)
	}
	if order.CouponApplications[0].FundedBy != model.CouponFundedBySeller ||
		order.CouponApplications[1].FundedBy != model.CouponFundedByPlatform {
		t.Fatalf("coupon application order/funding was not preserved: %+v", order.CouponApplications)
	}
}

func TestCheckoutRejectsIdempotencyKeyReuseForDifferentRequest(t *testing.T) {
	userID := model.NewID()
	checkouts := &checkoutReceiptRepo{items: map[string]*model.CheckoutRequest{
		"reused-checkout-key": {
			UserID: userID, Key: "reused-checkout-key",
			Fingerprint: checkoutFingerprint(nil, ""), OrderCount: 1,
		},
	}}
	uc := NewCartUsecase(
		&checkoutCartRepo{},
		&checkoutProductRepo{},
		&checkoutUserRepo{},
		&checkoutOrderRepo{},
		checkouts,
		&stockReservationFake{},
		15*time.Minute,
		checkoutTx{},
		nil,
	)
	_, _, err := uc.Checkout(
		context.Background(),
		userID,
		map[string]bool{model.NewID().Hex() + ":*": true},
		"reused-checkout-key",
		"",
	)
	if !errors.Is(err, domain.ErrIdempotencyConflict) {
		t.Fatalf("expected idempotency conflict, got %v", err)
	}
}

type checkoutTx struct{}

func (checkoutTx) WithinTransaction(ctx context.Context, fn func(context.Context) error) error {
	return fn(ctx)
}

type checkoutReceiptRepo struct {
	items map[string]*model.CheckoutRequest
}

func (r *checkoutReceiptRepo) Find(_ context.Context, _ model.ID, key string) (*model.CheckoutRequest, error) {
	return r.items[key], nil
}

func (r *checkoutReceiptRepo) FindByID(
	_ context.Context,
	id model.ID,
) (*model.CheckoutRequest, error) {
	for _, item := range r.items {
		if item.ID == id {
			return item, nil
		}
	}
	return nil, nil
}

func (r *checkoutReceiptRepo) FindByOrder(
	_ context.Context,
	customerID, orderID model.ID,
) (*model.CheckoutRequest, error) {
	for _, item := range r.items {
		if item.UserID != customerID {
			continue
		}
		for _, candidate := range item.OrderIDs {
			if candidate == orderID {
				return item, nil
			}
		}
	}
	return nil, nil
}

func (r *checkoutReceiptRepo) Create(_ context.Context, request *model.CheckoutRequest) error {
	if request.ID.IsZero() {
		request.ID = model.NewID()
	}
	r.items[request.Key] = request
	return nil
}

func (r *checkoutReceiptRepo) FindByPaymentReference(
	_ context.Context,
	reference string,
) (*model.CheckoutRequest, error) {
	for _, item := range r.items {
		if item.PaymentReference == reference {
			return item, nil
		}
	}
	return nil, nil
}

func (r *checkoutReceiptRepo) SetPayment(
	_ context.Context,
	id model.ID,
	provider, reference, clientSecret, status string,
) error {
	for _, item := range r.items {
		if item.ID == id {
			item.PaymentProvider = provider
			item.PaymentReference = reference
			item.PaymentClientSecret = clientSecret
			item.PaymentStatus = status
		}
	}
	return nil
}

func (r *checkoutReceiptRepo) SetPaymentStatus(
	_ context.Context,
	id model.ID,
	status string,
) error {
	for _, item := range r.items {
		if item.ID == id {
			item.PaymentStatus = status
		}
	}
	return nil
}

func (r *checkoutReceiptRepo) TransitionPaymentStatus(
	_ context.Context,
	id model.ID,
	from, to string,
) (bool, error) {
	for _, item := range r.items {
		if item.ID == id && item.PaymentStatus == from {
			item.PaymentStatus = to
			return true, nil
		}
	}
	return false, nil
}

type stockReservationFake struct {
	items []model.StockReservation
}

type inventoryMovementFake struct {
	items []model.InventoryMovement
}

func (f *inventoryMovementFake) AppendMany(
	_ context.Context,
	movements []model.InventoryMovement,
) error {
	seen := make(map[string]bool, len(f.items))
	for _, item := range f.items {
		seen[item.ReservationID.Hex()+":"+item.Type] = true
	}
	for _, movement := range movements {
		key := movement.ReservationID.Hex() + ":" + movement.Type
		if seen[key] {
			continue
		}
		seen[key] = true
		f.items = append(f.items, movement)
	}
	return nil
}

func (f *inventoryMovementFake) PageBySeller(
	_ context.Context,
	sellerID model.ID,
	page, limit int,
) (*model.InventoryMovementPage, error) {
	items := make([]model.InventoryMovement, 0)
	for _, movement := range f.items {
		if movement.SellerID == sellerID {
			items = append(items, movement)
		}
	}
	return &model.InventoryMovementPage{
		Items: items,
		Meta:  model.PageMeta{Page: page, Limit: limit, Total: int64(len(items))},
	}, nil
}

func (r *stockReservationFake) CreateMany(
	_ context.Context,
	reservations []model.StockReservation,
) error {
	r.items = append(r.items, reservations...)
	return nil
}

func (r *stockReservationFake) FindByCheckout(
	_ context.Context,
	checkoutID model.ID,
) ([]model.StockReservation, error) {
	items := make([]model.StockReservation, 0)
	for _, reservation := range r.items {
		if reservation.CheckoutID == checkoutID {
			items = append(items, reservation)
		}
	}
	return items, nil
}

func (r *stockReservationFake) TransitionCheckout(
	_ context.Context,
	checkoutID model.ID,
	from, to, reason string,
	purgeAt time.Time,
) (int64, error) {
	var changed int64
	for index := range r.items {
		if r.items[index].CheckoutID == checkoutID && r.items[index].Status == from {
			r.items[index].Status = to
			r.items[index].Reason = reason
			r.items[index].PurgeAt = &purgeAt
			changed++
		}
	}
	return changed, nil
}

func (r *stockReservationFake) FindExpiredCheckoutIDs(
	_ context.Context,
	now time.Time,
	limit int,
) ([]model.ID, error) {
	seen := map[model.ID]bool{}
	ids := make([]model.ID, 0)
	for _, reservation := range r.items {
		if reservation.Status != model.StockReservationReserved ||
			reservation.ExpiresAt.After(now) || seen[reservation.CheckoutID] {
			continue
		}
		seen[reservation.CheckoutID] = true
		ids = append(ids, reservation.CheckoutID)
		if len(ids) == limit {
			break
		}
	}
	return ids, nil
}

type checkoutCartRepo struct {
	cart *model.Cart
}

func (r *checkoutCartRepo) Get(_ context.Context, _ model.ID) (*model.Cart, error) {
	return r.cart, nil
}

func (r *checkoutCartRepo) Save(_ context.Context, cart *model.Cart) error {
	r.cart = cart
	return nil
}

type checkoutOrderRepo struct {
	orders         []model.Order
	verified       bool
	deliveredCount int64
}

func (r *checkoutOrderRepo) CreateMany(_ context.Context, orders []model.Order) error {
	for i := range orders {
		if orders[i].ID.IsZero() {
			orders[i].ID = model.NewID()
		}
	}
	r.orders = append(r.orders, orders...)
	return nil
}

func (r *checkoutOrderRepo) FindBySeller(context.Context, model.ID) ([]model.Order, error) {
	return r.orders, nil
}

func (r *checkoutOrderRepo) FindByCustomer(context.Context, model.ID) ([]model.Order, error) {
	return r.orders, nil
}

func (r *checkoutOrderRepo) FindByCustomerAndID(
	_ context.Context,
	_ model.ID,
	orderID model.ID,
) (*model.Order, error) {
	for i := range r.orders {
		if r.orders[i].ID == orderID {
			return &r.orders[i], nil
		}
	}
	return nil, nil
}

func (r *checkoutOrderRepo) FindBySellerAndID(
	_ context.Context,
	_ model.ID,
	orderID model.ID,
) (*model.Order, error) {
	for i := range r.orders {
		if r.orders[i].ID == orderID {
			return &r.orders[i], nil
		}
	}
	return nil, nil
}

func (r *checkoutOrderRepo) ChangeAddress(
	context.Context, model.ID, model.ID, string, model.ShippingAddress,
) (bool, error) {
	return false, nil
}

func (r *checkoutOrderRepo) UpdateFulfillment(
	_ context.Context,
	orderID, _ model.ID,
	fromStatus, toStatus, carrier, tracking string,
) (bool, error) {
	for i := range r.orders {
		if r.orders[i].ID == orderID && r.orders[i].Status == fromStatus {
			r.orders[i].Status = toStatus
			r.orders[i].TrackingCarrier = carrier
			r.orders[i].TrackingNumber = tracking
			return true, nil
		}
	}
	return false, nil
}

func (r *checkoutOrderRepo) FindAll(context.Context) ([]model.Order, error) {
	return r.orders, nil
}

func (r *checkoutOrderRepo) UpdatePaymentByIDs(
	_ context.Context,
	ids []model.ID,
	provider, reference, paymentStatus, orderStatus string,
) error {
	selected := make(map[model.ID]bool, len(ids))
	for _, id := range ids {
		selected[id] = true
	}
	for i := range r.orders {
		if selected[r.orders[i].ID] {
			r.orders[i].PaymentProvider = provider
			r.orders[i].PaymentReference = reference
			r.orders[i].PaymentStatus = paymentStatus
			r.orders[i].Status = orderStatus
		}
	}
	return nil
}

func (r *checkoutOrderRepo) CancelByIDs(
	ctx context.Context, ids []model.ID, provider, reference, reason string,
) error {
	for i := range r.orders {
		if slices.Contains(ids, r.orders[i].ID) {
			r.orders[i].CancelReason = reason
		}
	}
	return r.UpdatePaymentByIDs(ctx, ids, provider, reference, model.PaymentStatusFailed, model.OrderStatusCancelled)
}

func (*checkoutOrderRepo) MarkPartlyRefunded(context.Context, model.ID, string, int64, int64) (bool, error) {
	return false, nil
}

func (r *checkoutOrderRepo) MarkRefunded(
	_ context.Context,
	orderID model.ID,
	paymentReference string,
) (bool, error) {
	for i := range r.orders {
		if r.orders[i].ID == orderID &&
			r.orders[i].PaymentReference == paymentReference &&
			r.orders[i].PaymentStatus == model.PaymentStatusPaid {
			r.orders[i].PaymentStatus = model.PaymentStatusRefunded
			r.orders[i].Status = model.OrderStatusRefunded
			return true, nil
		}
	}
	return false, nil
}

func (r *checkoutOrderRepo) HasDeliveredProduct(
	context.Context,
	model.ID,
	model.ID,
) (bool, error) {
	return r.verified, nil
}

func (r *checkoutOrderRepo) CountDeliveredByCustomer(
	context.Context,
	model.ID,
	time.Time,
) (int64, error) {
	return r.deliveredCount, nil
}

func (r *checkoutOrderRepo) SellerAnalytics(
	context.Context,
	model.ID,
	time.Time,
	time.Time,
) (*model.SellerAnalytics, error) {
	return &model.SellerAnalytics{}, nil
}

func (*checkoutOrderRepo) SellerPublicMetrics(
	context.Context,
	model.ID,
) (*model.SellerPublicMetrics, error) {
	return &model.SellerPublicMetrics{}, nil
}

func (*checkoutOrderRepo) SellerUnitsBought(
	context.Context,
	model.ID,
	[]model.ID,
	time.Time,
	time.Time,
) (map[model.ID]int64, error) {
	return map[model.ID]int64{}, nil
}

type checkoutProductRepo struct {
	products map[model.ID]*model.Product
}

func (r *checkoutProductRepo) FindByID(_ context.Context, id model.ID) (*model.Product, error) {
	return r.products[id], nil
}

func (r *checkoutProductRepo) ReserveStock(
	_ context.Context,
	id model.ID,
	_ string,
	quantity int,
) (bool, error) {
	product := r.products[id]
	if product == nil || product.Stock < quantity {
		return false, nil
	}
	product.Stock -= quantity
	return true, nil
}

func (r *checkoutProductRepo) RestoreStock(
	_ context.Context,
	id model.ID,
	_ string,
	quantity int,
) error {
	if product := r.products[id]; product != nil {
		product.Stock += quantity
	}
	return nil
}

func (*checkoutProductRepo) Create(context.Context, *model.Product) error { return nil }
func (*checkoutProductRepo) FindPage(context.Context, model.ProductQuery) (*model.ProductPage, error) {
	return &model.ProductPage{}, nil
}
func (*checkoutProductRepo) FindAllAdmin(context.Context) ([]model.Product, error) {
	return nil, nil
}
func (*checkoutProductRepo) FindBySeller(context.Context, model.ID) ([]model.Product, error) {
	return nil, nil
}
func (r *checkoutProductRepo) FindByIDs(
	_ context.Context,
	ids []model.ID,
) ([]model.Product, error) {
	products := make([]model.Product, 0, len(ids))
	for _, id := range ids {
		if product := r.products[id]; product != nil {
			products = append(products, *product)
		}
	}
	return products, nil
}
func (*checkoutProductRepo) Update(context.Context, model.ID, model.ID, model.Product) (bool, error) {
	return false, nil
}
func (*checkoutProductRepo) Delete(context.Context, model.ID, model.ID) (bool, error) {
	return false, nil
}
func (*checkoutProductRepo) SetQuantityDiscount(context.Context, model.ID, model.ID, *model.QuantityDiscount) (bool, error) {
	panic("unexpected SetQuantityDiscount call")
}

func (*checkoutProductRepo) ChangeMany(context.Context, []model.ID, model.ID, model.ProductBulkChange) error {
	panic("unexpected ChangeMany call")
}

func (*checkoutProductRepo) SetHidden(context.Context, model.ID, model.ID, bool, *time.Time) (bool, error) {
	panic("unexpected SetHidden call")
}

func (*checkoutProductRepo) DeleteAny(context.Context, model.ID) (bool, error) {
	return false, nil
}
func (*checkoutProductRepo) UpdateRating(context.Context, model.ID, model.ReviewSummary) error {
	return nil
}
func (*checkoutProductRepo) IncrementWishlist(context.Context, model.ID, int64) error {
	return nil
}
func (*checkoutProductRepo) IncrementUniqueViews(context.Context, model.ID, int64) error {
	return nil
}
func (*checkoutProductRepo) CountBySeller(context.Context, model.ID, int) (int64, int64, error) {
	return 0, 0, nil
}

func (*checkoutProductRepo) CategoriesBySeller(
	context.Context,
	model.ID,
) ([]string, error) {
	return []string{}, nil
}

func (*checkoutProductRepo) RecordPaidSales(
	context.Context,
	model.ID,
	[]model.ID,
) error {
	return nil
}

type checkoutUserRepo struct {
	user *model.User
}

func (r *checkoutUserRepo) FindByID(context.Context, model.ID) (*model.User, error) {
	return r.user, nil
}
func (*checkoutUserRepo) Create(context.Context, *model.User) error { return nil }
func (*checkoutUserRepo) FindByEmail(context.Context, string) (*model.User, error) {
	return nil, nil
}
func (*checkoutUserRepo) FindAll(context.Context) ([]model.User, error) { return nil, nil }
func (*checkoutUserRepo) SetBanned(context.Context, model.ID, bool) error {
	return nil
}
func (*checkoutUserRepo) UpdateProfile(context.Context, model.ID, model.UpdateProfileRequest) error {
	return nil
}
func (*checkoutUserRepo) ApplySeller(context.Context, model.ID, model.SellerApplyRequest) error {
	return nil
}
func (*checkoutUserRepo) ApproveSeller(context.Context, model.ID) error { return nil }

func (*checkoutUserRepo) MarkEmailVerified(context.Context, model.ID, time.Time) error { return nil }

func (*checkoutUserRepo) UpdatePassword(context.Context, model.ID, string, time.Time) error {
	return nil
}

func TestCheckoutSnapshotsChosenAddressAndRejectsKeyReuseWithAnotherAddress(t *testing.T) {
	userID := model.NewID()
	sellerID := model.NewID()
	productID := model.NewID()
	product := &model.Product{
		ID: productID, SellerID: sellerID, Name: "Keyboard", PriceSatang: 10000, Stock: 5,
	}
	home := model.Address{
		ID: model.NewID(), RecipientName: "Ada Lovelace", Phone: "0812345678",
		Line1: "99/1 Sukhumvit Rd", Subdistrict: "Khlong Toei", District: "Khlong Toei",
		Province: "Bangkok", PostalCode: "10110", IsDefault: true,
	}
	office := home
	office.ID, office.Line1, office.IsDefault = model.NewID(), "1 Silom Rd", false
	user := &model.User{
		ID: userID, Name: "Ada", Lastname: "Lovelace", Address: home.Formatted(),
		Addresses: []model.Address{home, office},
	}
	orders := &checkoutOrderRepo{}
	uc := NewCartUsecase(
		&checkoutCartRepo{cart: &model.Cart{ID: model.NewID(), UserID: userID}},
		&checkoutProductRepo{products: map[model.ID]*model.Product{productID: product}},
		&checkoutUserRepo{user: user},
		orders,
		&checkoutReceiptRepo{items: map[string]*model.CheckoutRequest{}},
		&stockReservationFake{},
		15*time.Minute,
		checkoutTx{},
		nil,
	)
	ctx := context.Background()

	const key = "buy-now-address-0001"
	if _, err := uc.BuyNowCoupons(
		ctx, userID, productID, "", 1, key, model.CouponSelection{}, office.ID, " Ring twice,\n please ", 0,
	); err != nil {
		t.Fatalf("buy now failed: %v", err)
	}
	order := orders.orders[0]
	if order.ShippingAddress == nil || order.ShippingAddress.AddressID != office.ID ||
		order.ShippingAddress.Phone != "0812345678" ||
		order.DeliveryAddress != "1 Silom Rd, Khlong Toei, Khlong Toei, Bangkok 10110" {
		t.Fatalf("order should snapshot the chosen address: %+v %q", order.ShippingAddress, order.DeliveryAddress)
	}

	if order.CustomerNote != "Ring twice, please" {
		t.Fatalf("customer note = %q", order.CustomerNote)
	}
	if _, err := uc.BuyNowCoupons(
		ctx, userID, productID, "", 1, key, model.CouponSelection{}, office.ID, "Another note", 0,
	); !errors.Is(err, domain.ErrIdempotencyConflict) {
		t.Fatalf("reusing a key with another note must conflict, got %v", err)
	}
	if _, err := uc.BuyNowCoupons(
		ctx, userID, productID, "", 1, "buy-now-long-note-01", model.CouponSelection{}, office.ID,
		strings.Repeat("ก", model.OrderNoteMaxLength+1), 0,
	); !errors.Is(err, domain.ErrInvalidOrderNote) {
		t.Fatalf("a long note should be refused, got %v", err)
	}

	// Editing the book afterwards must not change the stored snapshot.
	user.Addresses[1].Line1 = "changed later"
	if order.ShippingAddress.Line1 != "1 Silom Rd" {
		t.Fatal("order snapshot must be a copy, not a reference to the book")
	}

	if _, err := uc.BuyNowCoupons(
		ctx, userID, productID, "", 1, key, model.CouponSelection{}, home.ID, "Ring twice, please", 0,
	); !errors.Is(err, domain.ErrIdempotencyConflict) {
		t.Fatalf("reusing a key with another address must conflict, got %v", err)
	}
	if _, err := uc.BuyNowCoupons(
		ctx, userID, productID, "", 1, "buy-now-address-0002", model.CouponSelection{}, model.NewID(), "", 0,
	); !errors.Is(err, domain.ErrAddressNotFound) {
		t.Fatalf("unknown address should be rejected, got %v", err)
	}
	if len(orders.orders) != 1 || product.Stock != 4 {
		t.Fatalf("rejected requests must not create orders or hold stock: orders=%d stock=%d", len(orders.orders), product.Stock)
	}
}

func TestCheckoutWithoutAnyAddressAsksForOne(t *testing.T) {
	userID := model.NewID()
	productID := model.NewID()
	uc := NewCartUsecase(
		&checkoutCartRepo{cart: &model.Cart{
			ID: model.NewID(), UserID: userID,
			Items: []model.CartItem{{ProductID: productID, Quantity: 1}},
		}},
		&checkoutProductRepo{products: map[model.ID]*model.Product{productID: {
			ID: productID, SellerID: model.NewID(), Name: "Mouse", PriceSatang: 5000, Stock: 1,
		}}},
		&checkoutUserRepo{user: &model.User{ID: userID, Name: "Ada"}},
		&checkoutOrderRepo{},
		&checkoutReceiptRepo{items: map[string]*model.CheckoutRequest{}},
		&stockReservationFake{},
		15*time.Minute,
		checkoutTx{},
		nil,
	)

	_, _, err := uc.Checkout(context.Background(), userID, nil, "checkout-no-address-01", "")
	if !errors.Is(err, domain.ErrDeliveryAddressRequired) {
		t.Fatalf("expected ErrDeliveryAddressRequired, got %v", err)
	}
}

func (*checkoutUserRepo) Page(context.Context, model.PageRequest, model.UserListFilter) ([]model.User, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}

func (*checkoutOrderRepo) SellerLinesSold(context.Context, model.ID, time.Time, time.Time) ([]model.SoldLine, error) {
	return nil, nil
}

func (*checkoutOrderRepo) PageBySeller(context.Context, model.ID, model.OrderListQuery) ([]model.Order, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}

func (*checkoutOrderRepo) PageByCustomer(context.Context, model.ID, model.OrderListQuery) ([]model.Order, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}

func (*checkoutOrderRepo) Page(context.Context, model.PageRequest, string) ([]model.Order, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}

func (*checkoutProductRepo) PageAdmin(context.Context, model.PageRequest, string) ([]model.Product, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}

func (*checkoutProductRepo) PageBySeller(context.Context, model.ID, model.PageRequest) ([]model.Product, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}

func (t checkoutTx) WithinTransactionThen(ctx context.Context, fn func(context.Context) error, applied func()) error {
	if err := t.WithinTransaction(ctx, fn); err != nil {
		return err
	}
	applied()
	return nil
}
