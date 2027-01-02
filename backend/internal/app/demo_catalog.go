package app

import (
	"bytes"
	"context"
	"fmt"
	"image"
	"image/color"
	"image/png"
	"log/slog"
	"time"

	"ecommerce/backend/internal/adapter/mongodb/repository"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
)

// demoPhotoSize is the edge of the square product photos the seed renders.
const demoPhotoSize = 800

type demoProduct struct {
	name        string
	category    string
	price       float64
	stock       int
	description string
	variants    []model.ProductVariantRequest
	// from and to are the photo's gradient colours.
	from, to color.RGBA
}

// demoProducts covers what the screens need: every app category, a product
// with size variants, one sold out and one low on stock.
var demoProducts = []demoProduct{
	{name: "Wireless Noise-Cancelling Headphones", category: "Electronics", price: 3290, stock: 25,
		description: "Over-ear headphones with active noise cancelling and 40 hours of battery.",
		from:        rgb(79, 70, 229), to: rgb(6, 182, 212)},
	{name: "Smart Fitness Watch", category: "Electronics", price: 2590, stock: 40,
		description: "Heart rate, sleep and GPS tracking with a week of battery life.",
		from:        rgb(15, 23, 42), to: rgb(34, 197, 94)},
	{name: "Mechanical Keyboard RGB", category: "Electronics", price: 1890, stock: 3,
		description: "Hot-swappable switches, per-key lighting and a detachable USB-C cable.",
		from:        rgb(124, 58, 237), to: rgb(236, 72, 153)},
	{name: "Bluetooth Speaker", category: "Electronics", price: 1290, stock: 50,
		description: "Waterproof portable speaker with 12 hours of playback.",
		from:        rgb(190, 18, 60), to: rgb(249, 115, 22)},
	{name: "Cotton Oversized T-Shirt", category: "Fashion", price: 390, stock: 120,
		description: "Heavyweight cotton tee with a relaxed fit.",
		variants: []model.ProductVariantRequest{
			{SKU: "TEE-S", Name: "Size S", Options: map[string]string{"size": "S"}, Price: 390, Stock: 40},
			{SKU: "TEE-M", Name: "Size M", Options: map[string]string{"size": "M"}, Price: 390, Stock: 50},
			{SKU: "TEE-L", Name: "Size L", Options: map[string]string{"size": "L"}, Price: 420, Stock: 30},
		},
		from: rgb(245, 158, 11), to: rgb(239, 68, 68)},
	{name: "Leather Backpack", category: "Fashion", price: 2190, stock: 15,
		description: "Full-grain leather backpack with a padded 15-inch laptop sleeve.",
		from:        rgb(120, 53, 15), to: rgb(217, 119, 6)},
	{name: "Thai Jasmine Rice 5kg", category: "Food", price: 245, stock: 80,
		description: "New-crop Hom Mali jasmine rice from Surin.",
		from:        rgb(132, 204, 22), to: rgb(21, 128, 61)},
	{name: "Doi Chang Coffee Beans 500g", category: "Food", price: 450, stock: 60,
		description: "Medium-roast Arabica from Doi Chang, Chiang Rai.",
		from:        rgb(180, 83, 9), to: rgb(251, 191, 36)},
	{name: "Running Sneakers", category: "Sports", price: 1990, stock: 30,
		description: "Lightweight cushioned running shoes with a breathable mesh upper.",
		from:        rgb(14, 165, 233), to: rgb(99, 102, 241)},
	{name: "Vitamin C Brightening Serum", category: "Beauty", price: 690, stock: 0,
		description: "15% vitamin C serum for daily use. Back in stock soon.",
		from:        rgb(219, 39, 119), to: rgb(253, 186, 116)},
}

func rgb(r, g, b uint8) color.RGBA { return color.RGBA{R: r, G: g, B: b, A: 255} }

// demoCatalogSeeder holds the use cases the seed goes through, so the demo
// store gets the same reservations, ledger entries, coupon redemptions,
// payments and notifications as one built by hand through the API.
type demoCatalogSeeder struct {
	users         *repository.UserRepository
	products      *repository.ProductRepository
	images        *usecase.ImageUsecase
	catalog       *usecase.ProductUsecase
	sellerProfile *usecase.SellerProfileUsecase
	coupons       *usecase.CouponUsecase
	couponWallet  *usecase.CouponWalletUsecase
	addresses     *usecase.AddressUsecase
	engagement    *usecase.EngagementUsecase
	cart          *usecase.CartUsecase
	payments      *usecase.PaymentUsecase
	orders        *usecase.OrderUsecase
	support       *usecase.SupportUsecase
	refunds       *usecase.RefundUsecase
	restockAlerts *usecase.RestockAlertUsecase
	questions     *usecase.ProductQuestionUsecase
	flashSales    *usecase.FlashSaleUsecase
	reports       *usecase.ContentReportUsecase
	chats         *usecase.ChatUsecase
}

// seed builds the demo store once. It does nothing when the demo seller
// already has products, so restarts never duplicate it and an existing
// catalog is left alone.
func (s demoCatalogSeeder) seed(ctx context.Context) error {
	customer, err := s.demoUser(ctx, "test@example.com")
	if err != nil {
		return err
	}
	seller, err := s.demoUser(ctx, "seller@example.com")
	if err != nil {
		return err
	}
	admin, err := s.demoUser(ctx, "admin@example.com")
	if err != nil {
		return err
	}
	_, existing, err := s.products.PageBySeller(ctx, seller.ID, model.PageRequest{Page: 1, Limit: 1})
	if err != nil {
		return fmt.Errorf("demo catalog: check existing products: %w", err)
	}
	if existing.Total > 0 {
		slog.InfoContext(ctx, "demo catalog already present", "products", existing.Total)
		return nil
	}

	if _, err := s.sellerProfile.UpdateMine(ctx, seller.ID, model.SellerProfileRequest{
		Description:           "Demo Seller Shop sells electronics, fashion, food, sports and beauty goods with fast shipping from Bangkok.",
		Location:              "Bangkok",
		ShippingPolicy:        "Ships within 1-2 business days by Kerry or Flash Express.",
		ReturnPolicy:          "Returns accepted within 7 days of delivery for unused items.",
		ShippingFeeSatang:     4_000,
		FreeShippingMinSatang: 150_000,
		PackingDays:           new(1),
		DeliveryMinDays:       new(1),
		DeliveryMaxDays:       new(3),
	}); err != nil {
		return fmt.Errorf("demo catalog: seller profile: %w", err)
	}

	products := make(map[string]*model.Product, len(demoProducts))
	for _, item := range demoProducts {
		product, err := s.createProduct(ctx, seller.ID, item)
		if err != nil {
			return err
		}
		products[item.name] = product
	}

	now := time.Now().UTC()
	shopCoupon, err := s.coupons.CreateSeller(ctx, seller.ID, model.CouponRequest{
		Code: "SHOP10", Description: "10% off Demo Seller Shop",
		Status: model.CouponStatusActive, Visibility: model.CouponVisibilityPublic,
		DiscountType: "percent", DiscountValue: 10, MaxDiscountSatang: 30_000,
		StartsAt: now.Add(-time.Hour), EndsAt: now.AddDate(0, 3, 0),
	})
	if err != nil {
		return fmt.Errorf("demo catalog: shop coupon: %w", err)
	}
	if err := s.couponWallet.Save(ctx, customer.ID, shopCoupon.ID); err != nil {
		return fmt.Errorf("demo catalog: saved voucher: %w", err)
	}
	if _, err := s.coupons.CreatePlatform(ctx, admin.ID, model.CouponRequest{
		Code: "WELCOME50", Description: "฿50 off orders from ฿500",
		Status: model.CouponStatusActive, Visibility: model.CouponVisibilityPublic,
		DiscountType: "fixed", DiscountValue: 5_000, MinSpendSatang: 50_000,
		StartsAt: now.Add(-time.Hour), EndsAt: now.AddDate(0, 3, 0),
	}); err != nil {
		return fmt.Errorf("demo catalog: platform coupon: %w", err)
	}

	home, err := s.addresses.Create(ctx, customer.ID, model.AddressRequest{
		RecipientName: "Test Customer", Phone: "0812345678",
		Line1: "99/1 Sukhumvit Rd", Line2: "Condo Tower A, Room 1203",
		Subdistrict: "Khlong Toei Nuea", District: "Watthana", Province: "Bangkok",
		PostalCode: "10110", IsDefault: true,
	})
	if err != nil {
		return fmt.Errorf("demo catalog: home address: %w", err)
	}
	if _, err := s.addresses.Create(ctx, customer.ID, model.AddressRequest{
		RecipientName: "Test Customer (Office)", Phone: "021234567",
		Line1: "1 Silom Rd", Subdistrict: "Silom", District: "Bang Rak", Province: "Bangkok",
		PostalCode: "10500",
	}); err != nil {
		return fmt.Errorf("demo catalog: office address: %w", err)
	}
	for _, name := range []string{"Smart Fitness Watch", "Leather Backpack", "Vitamin C Brightening Serum"} {
		if err := s.engagement.AddWishlist(ctx, customer.ID, products[name].ID); err != nil {
			return fmt.Errorf("demo catalog: wishlist %s: %w", name, err)
		}
	}
	if _, err := s.sellerProfile.Follow(ctx, customer.ID, string(seller.ID)); err != nil {
		return fmt.Errorf("demo catalog: follow shop: %w", err)
	}
	// One answered and one open question, so both states show.
	headphones := products["Wireless Noise-Cancelling Headphones"].ID
	answered, err := s.questions.Ask(ctx, customer.ID, headphones,
		model.ProductQuestionRequest{Question: "Do the ear cushions come off for cleaning?"})
	if err != nil {
		return fmt.Errorf("demo catalog: question: %w", err)
	}
	if _, err := s.questions.Answer(ctx, seller.ID, answered.ID,
		model.ProductAnswerRequest{Answer: "Yes, they clip off and replacements are available in the shop."}); err != nil {
		return fmt.Errorf("demo catalog: answer: %w", err)
	}
	openQuestion, err := s.questions.Ask(ctx, customer.ID, headphones,
		model.ProductQuestionRequest{Question: "Can I use them on a plane with the included cable?"})
	if err != nil {
		return fmt.Errorf("demo catalog: open question: %w", err)
	}
	// A short chat about the headphones; the customer's reply is unread, so
	// both inboxes show their states.
	chat, _, err := s.chats.Start(ctx, customer.ID, model.StartConversationRequest{
		SellerID: seller.ID.Hex(), ProductID: headphones.Hex(),
		Body: "Hi! Do the headphones come with a carrying case?",
	})
	if err != nil {
		return fmt.Errorf("demo catalog: chat: %w", err)
	}
	if _, err := s.chats.Messages(ctx, seller.ID, chat.ID, nil, 50); err != nil {
		return fmt.Errorf("demo catalog: chat read: %w", err)
	}
	for _, reply := range []struct {
		from model.ID
		body string
	}{
		{seller.ID, "Yes, a hard-shell case and a flight adapter are in the box."},
		{customer.ID, "Great, thank you! I'll order them today."},
	} {
		if _, err := s.chats.Send(ctx, reply.from, chat.ID, model.ChatMessageRequest{Body: reply.body}); err != nil {
			return fmt.Errorf("demo catalog: chat reply: %w", err)
		}
	}
	// The customer waits for the sold-out serum, so the seller sees demand.
	if _, err := s.restockAlerts.Subscribe(ctx, customer.ID, products["Vitamin C Brightening Serum"].ID); err != nil {
		return fmt.Errorf("demo catalog: restock alert: %w", err)
	}

	// Orders in each state the screens show. The unpaid one expires through
	// the reservation worker like any abandoned checkout.
	type line struct {
		product  string
		quantity int
	}
	checkouts := []struct {
		key     string
		lines   []line
		coupons model.CouponSelection
		pay     bool
		steps   []model.FulfillmentRequest
	}{
		{key: "demo-seed-checkout-delivered",
			lines:   []line{{"Wireless Noise-Cancelling Headphones", 1}, {"Doi Chang Coffee Beans 500g", 2}},
			coupons: model.CouponSelection{PlatformCode: "WELCOME50"}, pay: true,
			steps: []model.FulfillmentRequest{
				{Status: model.OrderStatusProcessing},
				{Status: model.OrderStatusShipped, TrackingCarrier: "Kerry Express", TrackingNumber: "KEX1234567890"},
				{Status: model.OrderStatusDelivered},
			}},
		{key: "demo-seed-checkout-shipped",
			lines:   []line{{"Bluetooth Speaker", 1}},
			coupons: model.CouponSelection{SellerCode: "SHOP10"}, pay: true,
			steps: []model.FulfillmentRequest{
				{Status: model.OrderStatusProcessing},
				{Status: model.OrderStatusShipped, TrackingCarrier: "Flash Express", TrackingNumber: "TH0198765432"},
			}},
		{key: "demo-seed-checkout-paid",
			lines: []line{{"Thai Jasmine Rice 5kg", 3}, {"Doi Chang Coffee Beans 500g", 1}}, pay: true},
		{key: "demo-seed-checkout-unpaid", lines: []line{{"Mechanical Keyboard RGB", 1}}},
	}
	var deliveredOrder model.ID
	for _, checkout := range checkouts {
		for _, item := range checkout.lines {
			if _, err := s.cart.Add(ctx, customer.ID, products[item.product].ID, "", item.quantity); err != nil {
				return fmt.Errorf("demo catalog: %s: add %s: %w", checkout.key, item.product, err)
			}
		}
		if _, _, err := s.cart.CheckoutCoupons(
			ctx, customer.ID, nil, checkout.key, checkout.coupons, home.ID, nil, 0,
		); err != nil {
			return fmt.Errorf("demo catalog: %s: checkout: %w", checkout.key, err)
		}
		session, err := s.payments.Prepare(ctx, customer.ID, checkout.key)
		if err != nil {
			return fmt.Errorf("demo catalog: %s: payment: %w", checkout.key, err)
		}
		if !checkout.pay {
			continue
		}
		if err := s.payments.ConfirmMock(ctx, customer.ID, session.Reference); err != nil {
			return fmt.Errorf("demo catalog: %s: confirm payment: %w", checkout.key, err)
		}
		for _, orderID := range session.OrderIDs {
			for _, step := range checkout.steps {
				if err := s.orders.UpdateFulfillment(ctx, seller.ID, model.ID(orderID), step); err != nil {
					return fmt.Errorf("demo catalog: %s: %s: %w", checkout.key, step.Status, err)
				}
			}
			if checkout.key == "demo-seed-checkout-delivered" {
				deliveredOrder = model.ID(orderID)
			}
		}
	}

	for _, review := range []struct {
		product string
		request model.ReviewRequest
	}{
		{"Wireless Noise-Cancelling Headphones", model.ReviewRequest{
			Rating: 5, Title: "Amazing sound", Body: "Noise cancelling works great on the BTS. Battery lasts all week."}},
		{"Doi Chang Coffee Beans 500g", model.ReviewRequest{
			Rating: 4, Title: "Smooth roast", Body: "Fresh beans and a smooth cup. One bag arrived slightly crushed."}},
	} {
		productID := products[review.product].ID
		if review.product == "Wireless Noise-Cancelling Headphones" {
			// One review shows a customer photo, so screens cover review photos.
			url, err := s.reviewPhoto(ctx, customer.ID, productID)
			if err != nil {
				return err
			}
			review.request.Photos = []string{url}
		}
		if err := s.engagement.Review(ctx, customer.ID, productID, review.request); err != nil {
			return fmt.Errorf("demo catalog: review %s: %w", review.product, err)
		}
	}
	// The seller reports a review and a question, so the admin report
	// queue has work to show.
	coffeeReviews, err := s.engagement.Reviews(ctx, products["Doi Chang Coffee Beans 500g"].ID, model.ReviewQuery{Limit: 10})
	if err != nil || len(coffeeReviews.Items) == 0 {
		return fmt.Errorf("demo catalog: coffee review: %w", err)
	}
	for _, report := range []model.ContentReportRequest{
		{TargetType: model.ReportTargetReview, TargetID: coffeeReviews.Items[0].ID.Hex(),
			Reason: model.ReportReasonOffTopic, Note: "This review is about the delivery, not the beans."},
		{TargetType: model.ReportTargetQuestion, TargetID: openQuestion.ID.Hex(),
			Reason: model.ReportReasonOther, Note: "The cable is listed in the product description."},
	} {
		if _, err := s.reports.Report(ctx, seller.ID, report); err != nil {
			return fmt.Errorf("demo catalog: report: %w", err)
		}
	}
	ticket, err := s.support.Create(ctx, customer.ID, model.CreateSupportTicketRequest{
		Subject:  "Where is my speaker order?",
		Category: "order",
		Message:  "Hi, my Bluetooth speaker shows shipped. When will it arrive in Bangkok?",
	})
	if err != nil {
		return fmt.Errorf("demo catalog: support ticket: %w", err)
	}
	if err := s.support.AdminReply(ctx, admin.ID, ticket.ID,
		"Hello! Flash Express estimates delivery tomorrow. Tracking TH0198765432."); err != nil {
		return fmt.Errorf("demo catalog: support reply: %w", err)
	}
	if _, err := s.refunds.Create(ctx, customer.ID, deliveredOrder,
		"One coffee bag arrived torn open, requesting a partial refund."); err != nil {
		return fmt.Errorf("demo catalog: refund request: %w", err)
	}

	// Two flash sales run for a week from the seed, after the orders above
	// so they claim no sale units; the sneakers in the cart show the price.
	for _, sale := range []struct {
		product          string
		percent, units   int
		perCustomerLimit int
	}{
		{"Running Sneakers", 20, 30, 2},
		{"Smart Fitness Watch", 15, 12, 1},
	} {
		now := time.Now().UTC()
		if _, err := s.flashSales.Create(ctx, seller.ID, model.FlashSaleRequest{
			ProductID: products[sale.product].ID.Hex(), DiscountPercent: sale.percent,
			QuantityLimit: sale.units, PerCustomerLimit: sale.perCustomerLimit,
			StartsAt: now, EndsAt: now.Add(7 * 24 * time.Hour),
		}); err != nil {
			return fmt.Errorf("demo catalog: flash sale %s: %w", sale.product, err)
		}
	}

	// Leave something in the cart and in the recently viewed rail.
	tee := products["Cotton Oversized T-Shirt"]
	if len(tee.Variants) > 1 {
		if _, err := s.cart.Add(ctx, customer.ID, tee.ID, tee.Variants[1].ID, 2); err != nil {
			return fmt.Errorf("demo catalog: cart t-shirt: %w", err)
		}
	}
	if _, err := s.cart.Add(ctx, customer.ID, products["Running Sneakers"].ID, "", 1); err != nil {
		return fmt.Errorf("demo catalog: cart sneakers: %w", err)
	}
	for _, name := range []string{"Doi Chang Coffee Beans 500g", "Bluetooth Speaker", "Wireless Noise-Cancelling Headphones"} {
		if err := s.engagement.RecordView(ctx, customer.ID, products[name].ID); err != nil {
			return fmt.Errorf("demo catalog: recently viewed %s: %w", name, err)
		}
	}
	slog.InfoContext(ctx, "seeded demo catalog", "products", len(demoProducts), "orders", len(checkouts))
	return nil
}

func (s demoCatalogSeeder) demoUser(ctx context.Context, email string) (*model.User, error) {
	user, err := s.users.FindByEmail(ctx, email)
	if err != nil {
		return nil, fmt.Errorf("demo catalog: find %s: %w", email, err)
	}
	if user == nil {
		return nil, fmt.Errorf("demo catalog: demo user %s is missing", email)
	}
	return user, nil
}

// reviewPhoto uploads a rendered customer photo through the review photo
// use case, which checks the delivered purchase like a real upload.
func (s demoCatalogSeeder) reviewPhoto(ctx context.Context, customerID, productID model.ID) (string, error) {
	photo, err := demoProductPhoto(demoProduct{
		from: color.RGBA{R: 38, G: 70, B: 83, A: 255}, to: color.RGBA{R: 233, G: 196, B: 106, A: 255},
	})
	if err != nil {
		return "", fmt.Errorf("demo catalog: render review photo: %w", err)
	}
	uploaded, err := s.engagement.UploadReviewPhoto(ctx, customerID, productID, photo)
	if err != nil {
		return "", fmt.Errorf("demo catalog: upload review photo: %w", err)
	}
	return uploaded.URL, nil
}

func (s demoCatalogSeeder) createProduct(
	ctx context.Context,
	sellerID model.ID,
	item demoProduct,
) (*model.Product, error) {
	photo, err := demoProductPhoto(item)
	if err != nil {
		return nil, fmt.Errorf("demo catalog: render %s: %w", item.name, err)
	}
	uploaded, err := s.images.Upload(ctx, model.ImagePurposeProduct, photo)
	if err != nil {
		return nil, fmt.Errorf("demo catalog: upload %s: %w", item.name, err)
	}
	product, err := s.catalog.Create(ctx, sellerID, model.ProductRequest{
		Name:        item.name,
		Description: item.description,
		Price:       item.price,
		Stock:       item.stock,
		Category:    item.category,
		Images:      []string{uploaded.URL},
		Variants:    item.variants,
	})
	if err != nil {
		return nil, fmt.Errorf("demo catalog: create %s: %w", item.name, err)
	}
	return product, nil
}

// demoProductPhoto renders a diagonal gradient with a soft disc as a product
// photo. Colours differ per product, so each gets its own stored image.
func demoProductPhoto(item demoProduct) ([]byte, error) {
	canvas := image.NewRGBA(image.Rect(0, 0, demoPhotoSize, demoPhotoSize))
	center := float64(demoPhotoSize) / 2
	radius := float64(demoPhotoSize) * 0.28
	for y := range demoPhotoSize {
		for x := range demoPhotoSize {
			t := float64(x+y) / float64(2*(demoPhotoSize-1))
			pixel := color.RGBA{
				R: mix(item.from.R, item.to.R, t),
				G: mix(item.from.G, item.to.G, t),
				B: mix(item.from.B, item.to.B, t),
				A: 255,
			}
			dx, dy := float64(x)-center, float64(y)-center
			if dx*dx+dy*dy <= radius*radius {
				pixel = color.RGBA{
					R: mix(pixel.R, 255, 0.35),
					G: mix(pixel.G, 255, 0.35),
					B: mix(pixel.B, 255, 0.35),
					A: 255,
				}
			}
			canvas.SetRGBA(x, y, pixel)
		}
	}
	var buffer bytes.Buffer
	if err := png.Encode(&buffer, canvas); err != nil {
		return nil, err
	}
	return buffer.Bytes(), nil
}

func mix(from, to uint8, t float64) uint8 {
	return uint8(float64(from) + (float64(to)-float64(from))*t + 0.5)
}
