package app

import (
	"context"
	"fmt"
	"net/http"
	"os"
	"time"

	"ecommerce/backend/internal/adapter/email"
	"ecommerce/backend/internal/adapter/http/handler"
	"ecommerce/backend/internal/adapter/http/middleware"
	"ecommerce/backend/internal/adapter/imaging"
	"ecommerce/backend/internal/adapter/mongodb/db"
	"ecommerce/backend/internal/adapter/mongodb/repository"
	"ecommerce/backend/internal/adapter/parcel"
	"ecommerce/backend/internal/adapter/payment"
	"ecommerce/backend/internal/adapter/push"
	"ecommerce/backend/internal/adapter/receipt"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/platform/config"
	"ecommerce/backend/internal/platform/metrics"
	"ecommerce/backend/internal/platform/observability"
	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"
	"go.opentelemetry.io/contrib/instrumentation/github.com/gin-gonic/gin/otelgin"
)

// Application is the fully wired HTTP application. Keeping construction
// separate from process lifecycle lets production and integration tests run
// the exact same routes and adapters without opening a real TCP listener.
type Application struct {
	Handler http.Handler
	// Workers run in every process: they serve this process's own requests
	// (chat streams, the email queue).
	Workers []func(context.Context)
	// BackgroundWorkers poll the database for work (notification fanout,
	// reservation expiry, restock alerts, refund reconciliation, push
	// delivery, backfills). APP_ROLE=api leaves them to a worker process.
	BackgroundWorkers []func(context.Context)
	// Close releases connections the application opened (the rate-limit
	// Redis client); call it after the HTTP server has shut down.
	Close func()
}

// Option adjusts the dependency graph built by New; tests use it to observe
// outbound side effects.
type Option func(*options)

type options struct {
	emailSender domain.EmailSender
}

// WithEmailSender replaces the configured email adapter, for example with a
// recorder in integration tests that need to read emailed codes.
func WithEmailSender(sender domain.EmailSender) Option {
	return func(o *options) { o.emailSender = sender }
}

// New builds the production dependency graph around an established MongoDB
// connection. Database connection, migrations, process signals, and shutdown
// remain owned by Run so callers can control those lifecycle boundaries.
// receiptStoreName heads customer receipts; it matches the app title.
const receiptStoreName = "ShopApp"

func New(cfg config.Config, mongoDB *db.Mongo, opts ...Option) (*Application, error) {
	var built options
	for _, opt := range opts {
		opt(&built)
	}
	emailSender := built.emailSender
	// Delivery leaves the request through an in-memory queue (see
	// email.QueuedSender); a sender given by tests stays synchronous.
	var emailQueue *email.QueuedSender
	// Order emails have their own durable queue and are sent by a worker.
	orderEmailSender := emailSender
	if emailSender == nil {
		emailSender = newEmailSender(cfg)
		orderEmailSender = emailSender
		if cfg.EmailQueueSize > 0 {
			emailQueue = email.NewQueuedSender(emailSender, cfg.EmailQueueSize, cfg.EmailQueueWorkers)
			emailQueue.OnResult = metrics.RecordEmail
			metrics.ObserveEmailQueue(emailQueue.Depth)
			emailSender = emailQueue
		}
	}
	userRepo := repository.NewUserRepository(mongoDB.Database)
	accountCodeRepo := repository.NewAccountCodeRepository(mongoDB.Database)
	productRepo := repository.NewProductRepository(mongoDB.Database)
	cartRepo := repository.NewCartRepository(mongoDB.Database)
	orderRepo := repository.NewOrderRepository(mongoDB.Database)
	checkoutRequestRepo := repository.NewCheckoutRequestRepository(mongoDB.Database)
	stockReservationRepo := repository.NewStockReservationRepository(mongoDB.Database)
	inventoryMovementRepo := repository.NewInventoryMovementRepository(mongoDB.Database)
	paymentWebhookEventRepo := repository.NewPaymentWebhookEventRepository(mongoDB.Database)
	refreshTokenRepo := repository.NewRefreshTokenRepository(mongoDB.Database)
	engagementRepo := repository.NewEngagementRepository(mongoDB.Database)
	couponRepo := repository.NewCouponRepository(mongoDB.Database)
	sellerProfileRepo := repository.NewSellerProfileRepository(mongoDB.Database)
	notificationRepo := repository.NewNotificationRepository(mongoDB.Database)
	notificationOutboxRepo := repository.NewNotificationOutboxRepository(mongoDB.Database)
	supportRepo := repository.NewSupportRepository(mongoDB.Database)
	refundRepo := repository.NewRefundRepository(mongoDB.Database)
	adminOperationsRepo := repository.NewAdminOperationsRepository(mongoDB.Database)
	txManager := repository.NewMongoTransactionManager(mongoDB.Client)
	// Running sales are read on every shopper product read; a short snapshot
	// serves them (never inside a transaction, so checkout prices are exact).
	flashSaleRepo := repository.NewCachedFlashSales(repository.NewFlashSaleRepository(mongoDB.Database), cfg.FlashSaleCacheTTL)
	// Shopper-facing reads see running flash sales; stock, payment, admin
	// and worker paths keep the stored products.
	pricedProducts := usecase.NewFlashSaleProducts(productRepo, flashSaleRepo)
	bundleRepo := repository.NewBundleRepository(mongoDB.Database)
	couponUsecase := usecase.NewCouponUsecase(couponRepo, pricedProducts).
		WithFollowerFanout(notificationOutboxRepo, txManager).
		WithBundles(bundleRepo)
	reservationTTL := cfg.CheckoutReservationTTL
	if reservationTTL <= 0 {
		reservationTTL = 15 * time.Minute
	}
	reservationRetention := cfg.ReservationRetention
	if reservationRetention <= 0 {
		reservationRetention = 30 * 24 * time.Hour
	}
	paymentEventRetention := cfg.PaymentEventRetention
	if paymentEventRetention <= 0 {
		paymentEventRetention = 90 * 24 * time.Hour
	}
	pointsUsecase := usecase.NewPointsUsecase(
		repository.NewPointsRepository(mongoDB.Database), orderRepo, txManager, observability.Workers{},
	).WithDelay(cfg.PointsDelay)
	stockReservationUsecase := usecase.NewStockReservationUsecase(
		stockReservationRepo,
		productRepo,
		checkoutRequestRepo,
		orderRepo,
		couponRepo,
		txManager,
		reservationRetention,
	).WithInventoryMovements(inventoryMovementRepo).WithFlashSales(flashSaleRepo).WithPoints(pointsUsecase).
		WithWorkObserver(observability.Workers{})

	var paymentGateway domain.PaymentGateway
	var refundGateway domain.RefundGateway
	if cfg.PaymentProvider == "stripe" {
		gateway := payment.NewStripeGateway(
			cfg.StripeSecretKey,
			cfg.StripePublishableKey,
			cfg.StripeWebhookSecret,
		)
		paymentGateway = gateway
		refundGateway = gateway
	} else {
		gateway := payment.NewMockGateway()
		paymentGateway = gateway
		refundGateway = gateway
	}
	// The seller ledger books delivered orders and completed refunds.
	payoutUsecase := usecase.NewSellerPayoutUsecase(
		repository.NewSellerLedgerRepository(mongoDB.Database),
		repository.NewPayoutRepository(mongoDB.Database),
		repository.NewPayoutAccountRepository(mongoDB.Database),
		orderRepo,
		sellerProfileRepo,
		cfg.PlatformCommissionBPS,
		time.Duration(cfg.PayoutHoldDays)*24*time.Hour,
	)
	refundUsecase := usecase.NewRefundUsecase(
		refundRepo,
		orderRepo,
		notificationRepo,
	).WithProvider(refundGateway).WithPayouts(payoutUsecase)
	returnRepo := repository.NewReturnRepository(mongoDB.Database)
	returnUsecase := usecase.NewReturnUsecase(
		returnRepo, orderRepo, refundRepo, refundUsecase, userRepo, notificationRepo,
	).WithRestock(txManager, checkoutRequestRepo, stockReservationRepo, productRepo, inventoryMovementRepo)
	returnHandler := handler.NewReturnHandler(returnUsecase)
	stockReservationUsecase.WithPaymentCancellation(paymentGateway)
	paymentUsecase := usecase.NewPaymentUsecase(
		paymentGateway,
		checkoutRequestRepo,
		orderRepo,
		txManager,
		notificationRepo,
	).WithCoupons(couponRepo).WithProductSales(productRepo).WithFlashSales(flashSaleRepo).WithPoints(pointsUsecase)
	paymentUsecase.WithInventoryReconciliation(
		stockReservationUsecase,
		paymentWebhookEventRepo,
		paymentEventRetention,
	).WithRefundReconciliation(refundUsecase)
	paymentUsecase.WithOrderCheckouts(checkoutRequestRepo).WithResultObserver(metrics.RecordPayment)

	if cfg.SeedDemoData {
		if err := seedDefaultTestUser(userRepo); err != nil {
			return nil, err
		}
	}

	tokenIssuer := func(
		userID string,
		email string,
		role []string,
		sessionID string,
		ttl time.Duration,
	) (string, error) {
		return middleware.GenerateSessionToken(cfg.JWTSecret, userID, email, role, sessionID, ttl)
	}
	twoFactorUsecase := usecase.NewTwoFactorUsecase(
		userRepo, repository.NewTwoFactorRepository(mongoDB.Database),
		adminOperationsRepo, txManager, cfg.JWTSecret,
	)
	authHandler := handler.NewAuthHandler(usecase.NewAuthUsecase(
		userRepo,
		refreshTokenRepo,
		tokenIssuer,
		cfg.AccessTokenTTL,
		cfg.RefreshTokenTTL,
	).WithSecondStep(twoFactorUsecase.Check).WithSignInNotice(usecase.NewSignInNotice(
		repository.NewSessionRepository(mongoDB.Database), notificationRepo, txManager,
	).SignedIn))
	accountHandler := handler.NewAccountHandler(usecase.NewAccountUsecase(
		userRepo, accountCodeRepo, refreshTokenRepo, emailSender, cfg.JWTSecret,
	).WithEmailChange(userRepo, notificationRepo, txManager))
	imageStore, mediaDir, err := newImageStore(cfg)
	if err != nil {
		return nil, err
	}
	imageUsecase := usecase.NewImageUsecase(imaging.NewProcessor(), imageStore, userRepo).
		WithLegacyImages(repository.NewLegacyImageRepository(mongoDB.Database))
	imageHandler := handler.NewImageHandler(imageUsecase)
	returnUsecase.WithPhotos(imageUsecase)
	privacyHandler := handler.NewPrivacyHandler(usecase.NewPrivacyUsecase(
		userRepo, userRepo, orderRepo, refundRepo, supportRepo,
		repository.NewPersonalDataRepository(mongoDB.Database),
	))
	accountDeletionHandler := handler.NewAccountDeletionHandler(usecase.NewAccountDeletionUsecase(
		userRepo, orderRepo, refundRepo, repository.NewAccountErasureRepository(mongoDB.Database), txManager,
	).WithReviewPhotoCleanup(imageUsecase).WithReturns(returnRepo))
	addressUsecase := usecase.NewAddressUsecase(userRepo, userRepo)
	addressHandler := handler.NewAddressHandler(addressUsecase)
	userHandler := handler.NewUserHandler(
		usecase.NewUserUsecase(userRepo).WithAddressBook(addressUsecase),
	)
	categoryRepo := repository.NewProductCategoryRepository(mongoDB.Database)
	productUsecase := usecase.NewProductUsecase(pricedProducts, userRepo).
		WithCategories(categoryRepo).
		WithStoredProducts(productRepo).
		WithFollowerFanout(notificationOutboxRepo, txManager)
	productHandler := handler.NewProductHandler(productUsecase)
	productImportHandler := handler.NewProductImportHandler(usecase.NewProductImportUsecase(
		repository.NewProductImportRepository(mongoDB.Database),
		pricedProducts, userRepo, notificationOutboxRepo, txManager, categoryRepo,
	), usecase.NewProductUpdateFileUsecase(
		repository.NewProductImportRepository(mongoDB.Database), productRepo, notificationOutboxRepo, txManager,
	))
	cartUsecase := usecase.NewCartUsecase(
		cartRepo,
		pricedProducts,
		userRepo,
		orderRepo,
		checkoutRequestRepo,
		stockReservationRepo,
		reservationTTL,
		txManager,
		couponUsecase,
	).WithFlashSales(flashSaleRepo).WithInventoryMovements(inventoryMovementRepo).WithShippingRates(sellerProfileRepo).WithBundles(bundleRepo).
		WithPoints(pointsUsecase)
	cartHandler := handler.NewCartHandler(cartUsecase, paymentUsecase)
	paymentHandler := handler.NewPaymentHandler(paymentUsecase)
	orderUsecase := usecase.NewOrderUsecase(
		orderRepo,
		notificationRepo,
		txManager,
	).WithCheckoutStatus(checkoutRequestRepo, stockReservationRepo).WithPayouts(payoutUsecase).WithAddressBook(userRepo)
	parcelTracker := newParcelTracker(cfg)
	if parcelTracker != nil {
		orderUsecase.WithParcelCarriers(parcelTracker.Carriers())
	}
	orderHandler := handler.NewOrderHandler(orderUsecase)
	receiptRenderer, err := receipt.NewRenderer(receiptStoreName)
	if err != nil {
		return nil, fmt.Errorf("receipt renderer: %w", err)
	}
	receiptHandler := handler.NewReceiptHandler(usecase.NewReceiptUsecase(orderRepo, receiptRenderer))
	pushTokenRepo := repository.NewPushTokenRepository(mongoDB.Database)
	pushPreferenceRepo := repository.NewNotificationPreferenceRepository(mongoDB.Database)
	pushHandler := handler.NewPushHandler(usecase.NewPushSettingsUsecase(pushTokenRepo, pushPreferenceRepo))
	pushSender, err := newPushSender(cfg)
	if err != nil {
		return nil, err
	}
	sellerHandler := handler.NewSellerHandler(
		usecase.NewSellerUsecase(pricedProducts, orderRepo).
			WithInventoryMovements(inventoryMovementRepo).
			WithReturns(returnRepo),
	)
	sellerProfileUsecase := usecase.NewSellerProfileUsecase(
		sellerProfileRepo,
		userRepo,
		pricedProducts,
		txManager,
	).WithMarketplaceGrowth(orderRepo, couponRepo, notificationRepo)
	sellerProfileHandler := handler.NewSellerProfileHandler(sellerProfileUsecase)
	marketplaceLinkHandler := handler.NewMarketplaceLinkHandler(
		productUsecase,
		sellerProfileUsecase,
		cfg,
	)
	productQuestionRepo := repository.NewProductQuestionRepository(mongoDB.Database)
	productQuestionUsecase := usecase.NewProductQuestionUsecase(
		productQuestionRepo, productRepo, userRepo, notificationRepo,
	)
	productQuestionHandler := handler.NewProductQuestionHandler(productQuestionUsecase)
	chatRepo := repository.NewChatRepository(mongoDB.Database)
	chatLive, err := newChatRealtime(cfg)
	if err != nil {
		return nil, err
	}
	chatEvents := chatLive.events
	shopStaffUsecase := usecase.NewShopStaffUsecase(
		repository.NewShopStaffRepository(mongoDB.Database), userRepo, chatRepo, notificationRepo, txManager,
	)
	chatAutoReply := usecase.NewChatAutoReplyUsecase(
		repository.NewChatAutoReplyRepository(mongoDB.Database), sellerProfileRepo)
	chatUsecase := usecase.NewChatUsecase(chatRepo, userRepo, productRepo, notificationRepo, txManager).
		WithPhotos(imageUsecase).
		WithEvents(chatEvents).
		WithAutoReply(chatAutoReply)
	chatHandler := handler.NewChatHandler(chatUsecase).WithStreamSlots(chatLive.slots)
	contentReportRepo := repository.NewContentReportRepository(mongoDB.Database)
	bannerRepo := repository.NewHomeBannerRepository(mongoDB.Database)
	adminUsecase := usecase.NewAdminUsecase(userRepo, productRepo, orderRepo).
		WithOperations(adminOperationsRepo, txManager).
		WithReservationMonitoring(stockReservationRepo).
		WithQuestions(productQuestionRepo).
		WithFlashSales(flashSaleRepo).
		WithPayouts(payoutUsecase).
		WithAdminAccess(userRepo, refreshTokenRepo).
		WithRecovery(notificationOutboxRepo, stockReservationUsecase).
		WithCategories(categoryRepo).
		WithBanners(bannerRepo, imageUsecase).
		WithContentModeration(usecase.ContentModeration{
			Reports:       contentReportRepo,
			Chats:         chatRepo,
			ChatEvents:    chatEvents,
			Reviews:       engagementRepo,
			Replies:       repository.NewReviewReplyRepository(mongoDB.Database),
			Notifications: notificationRepo,
			PhotoUsage:    repository.NewAccountErasureRepository(mongoDB.Database),
			PhotoFiles:    imageUsecase,
			News:          repository.NewShopNewsRepository(mongoDB.Database),
		})
	adminHandler := handler.NewAdminHandler(adminUsecase)
	contentReportUsecase := usecase.NewContentReportUsecase(contentReportRepo, engagementRepo, productQuestionRepo).
		WithChats(chatRepo).
		WithShopNews(repository.NewShopNewsRepository(mongoDB.Database))
	contentReportHandler := handler.NewContentReportHandler(contentReportUsecase)
	adminSalesHandler := handler.NewAdminSalesHandler(
		usecase.NewAdminSalesUsecase(repository.NewSalesReportRepository(mongoDB.Database)),
	)
	payoutHandler := handler.NewPayoutHandler(payoutUsecase, adminUsecase)
	flashSaleUsecase := usecase.NewFlashSaleUsecase(flashSaleRepo, pricedProducts).
		WithWishlistAlerts(notificationOutboxRepo, txManager)
	flashSaleHandler := handler.NewFlashSaleHandler(flashSaleUsecase)
	engagementUsecase := usecase.NewEngagementUsecase(
		engagementRepo,
		pricedProducts,
		orderRepo,
		userRepo,
		txManager,
	).WithReviewPhotos(imageUsecase)
	engagementHandler := handler.NewEngagementHandler(engagementUsecase)
	wishlistShareUsecase := usecase.NewWishlistShareUsecase(
		repository.NewWishlistShareRepository(mongoDB.Database), engagementUsecase)
	marketplaceLinkHandler.WithWishlists(wishlistShareUsecase)
	reviewReplyHandler := handler.NewReviewReplyHandler(usecase.NewReviewReplyUsecase(
		repository.NewReviewReplyRepository(mongoDB.Database), engagementRepo, productRepo, userRepo, notificationRepo,
	))
	reviewVoteHandler := handler.NewReviewVoteHandler(usecase.NewReviewVoteUsecase(
		repository.NewReviewVoteRepository(mongoDB.Database), engagementRepo, txManager,
	))
	searchSuggestionHandler := handler.NewSearchSuggestionHandler(
		usecase.NewSearchSuggestionUsecase(repository.NewSearchSuggestionRepository(mongoDB.Database)))
	recommendationHandler := handler.NewRecommendationHandler(usecase.NewRecommendationUsecase(
		repository.NewRecommendationRepository(mongoDB.Database), pricedProducts, engagementRepo,
	))
	couponHandler := handler.NewCouponHandler(couponUsecase)
	couponWalletUsecase := usecase.NewCouponWalletUsecase(
		couponUsecase, repository.NewCouponWalletRepository(mongoDB.Database),
	)
	notificationHandler := handler.NewNotificationHandler(
		usecase.NewNotificationUsecase(notificationRepo),
	)
	tabBadgesHandler := handler.NewTabBadgesHandler(
		usecase.NewTabBadgesUsecase(cartRepo, notificationRepo),
	)
	supportUsecase := usecase.NewSupportUsecase(supportRepo, notificationRepo).WithPhotos(imageUsecase)
	supportHandler := handler.NewSupportHandler(supportUsecase)
	refundHandler := handler.NewRefundHandler(refundUsecase)
	restockAlertUsecase := usecase.NewRestockAlertUsecase(
		repository.NewRestockAlertRepository(mongoDB.Database),
		productRepo,
		notificationRepo,
	)
	restockAlertHandler := handler.NewRestockAlertHandler(restockAlertUsecase)
	stockAlertUsecase := usecase.NewStockAlertUsecase(
		repository.NewStockAlertRepository(mongoDB.Database), productRepo, notificationRepo,
	).WithWorkObserver(observability.Workers{})

	// API replicas leave the demo catalog to the worker (or the single "all"
	// instance): two seeders starting together would both see no products.
	if cfg.SeedDemoCatalog && cfg.AppRole != "api" {
		seedCtx, cancelSeed := context.WithTimeout(context.Background(), 2*time.Minute)
		err := demoCatalogSeeder{
			users:         userRepo,
			products:      productRepo,
			images:        imageUsecase,
			catalog:       productUsecase,
			sellerProfile: sellerProfileUsecase,
			coupons:       couponUsecase,
			couponWallet:  couponWalletUsecase,
			addresses:     addressUsecase,
			engagement:    engagementUsecase,
			cart:          cartUsecase,
			payments:      paymentUsecase,
			orders:        orderUsecase,
			support:       supportUsecase,
			refunds:       refundUsecase,
			restockAlerts: restockAlertUsecase,
			questions:     productQuestionUsecase,
			flashSales:    flashSaleUsecase,
			reports:       contentReportUsecase,
			chats:         chatUsecase,
		}.seed(seedCtx)
		cancelSeed()
		if err != nil {
			return nil, err
		}
	}
	healthHandler := handler.NewHealthHandler(func(ctx context.Context) error {
		return mongoDB.Client.Ping(ctx, nil)
	})

	router := gin.New()
	// Order matters: assign a correlation id first so the recovery handler and
	// request logger can attach it; recover before the handlers run; time-box
	// and meter every request.
	router.Use(
		middleware.RequestID(),
		otelgin.Middleware(cfg.ServiceName),
		middleware.TraceContext(),
		middleware.Recovery(),
		middleware.RequestLogger(),
		metrics.Middleware(),
		// Shed before any work: past the in-flight cap a request is refused
		// fast rather than queued until its timeout.
		middleware.LoadShed(cfg.MaxInFlightRequests, cfg.LoadShedWait, metrics.RecordShed, loadShedExemptRoutes...),
		middleware.TimeoutWithOverrides(cfg.RequestTimeout, map[string]time.Duration{
			"/api/v1/admin/sales":        cfg.ReportRequestTimeout,
			"/api/v1/seller/orders/ship": cfg.ReportRequestTimeout,
		}),
		// The image uploads set their own, larger body limit.
		middleware.BodyLimit(cfg.RequestBodyLimit, imageUploadRoutes...),
	)
	if cfg.ResponseGzip {
		router.Use(middleware.Gzip())
	}
	router.Use(cors.New(cors.Config{
		AllowOrigins: cfg.AllowedOrigins,
		AllowMethods: []string{
			"GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS",
		},
		AllowHeaders: []string{
			"Origin", "Content-Type", "Accept", "Authorization",
			"Idempotency-Key", middleware.RequestIDHeader, "traceparent",
		},
		ExposeHeaders: []string{
			middleware.RequestIDHeader,
			middleware.TraceIDHeader,
		},
	}))

	sharedLimits, closeSharedLimits, err := newSharedRateLimits(cfg)
	if err != nil {
		return nil, err
	}
	registerRoutes(router, cfg, sharedLimits, routeHandlers{
		auth:            authHandler,
		twoFactor:       handler.NewTwoFactorHandler(twoFactorUsecase),
		user:            userHandler,
		address:         addressHandler,
		account:         accountHandler,
		accountDeletion: accountDeletionHandler,
		privacy:         privacyHandler,
		product:         productHandler,
		productImport:   productImportHandler,
		recommendation:  recommendationHandler,
		suggestion:      searchSuggestionHandler,
		reviewReply:     reviewReplyHandler,
		reviewVote:      reviewVoteHandler,
		cart:            cartHandler,
		payment:         paymentHandler,
		order:           orderHandler,
		seller:          sellerHandler,
		sellerProfile:   sellerProfileHandler,
		marketplaceLink: marketplaceLinkHandler,
		admin:           adminHandler,
		adminSales:      adminSalesHandler,
		contentReport:   contentReportHandler,
		engagement:      engagementHandler,
		coupon:          couponHandler,
		couponWallet:    handler.NewCouponWalletHandler(couponWalletUsecase),
		notification:    notificationHandler,
		tabBadges:       tabBadgesHandler,
		support:         supportHandler,
		refund:          refundHandler,
		restockAlert:    restockAlertHandler,
		session: handler.NewSessionHandler(
			usecase.NewSessionUsecase(repository.NewSessionRepository(mongoDB.Database), txManager, cfg.RefreshTokenTTL),
		),
		shopStaff:   handler.NewShopStaffHandler(shopStaffUsecase),
		staffAccess: shopStaffUsecase,
		wishlist:    handler.NewWishlistShareHandler(wishlistShareUsecase),
		shopCancel: handler.NewShopCancelHandler(usecase.NewShopCancelUsecase(
			orderRepo, refundUsecase, returnUsecase, checkoutRequestRepo, couponRepo, userRepo, adminOperationsRepo, notificationRepo,
		)),
		banner:     handler.NewHomeBannerHandler(usecase.NewHomeBannerUsecase(bannerRepo, pricedProducts), adminUsecase),
		category:   handler.NewProductCategoryHandler(usecase.NewProductCategoryUsecase(categoryRepo), adminUsecase),
		stockAlert: handler.NewStockAlertHandler(stockAlertUsecase),
		shopNews: handler.NewShopNewsHandler(usecase.NewShopNewsUsecase(
			repository.NewShopNewsRepository(mongoDB.Database), sellerProfileUsecase, productRepo,
			notificationOutboxRepo, txManager,
		)),
		points: handler.NewPointsHandler(pointsUsecase),
		bundle: handler.NewBundleHandler(usecase.NewBundleUsecase(bundleRepo, productRepo, pricedProducts)),
		shopSection: handler.NewShopSectionHandler(usecase.NewShopSectionUsecase(
			repository.NewShopSectionRepository(mongoDB.Database), productRepo, pricedProducts, sellerProfileUsecase,
		)),
		chatAutoReply: handler.NewChatAutoReplyHandler(chatAutoReply),
		quickReply: handler.NewQuickReplyHandler(usecase.NewQuickReplyUsecase(
			repository.NewQuickReplyRepository(mongoDB.Database),
		)),
		productQuestion: productQuestionHandler,
		chat:            chatHandler,
		returns:         returnHandler,
		receipt:         receiptHandler,
		sellerOrderFile: handler.NewSellerOrderFileHandler(
			usecase.NewSellerOrderFileUsecase(orderRepo, receiptRenderer),
			usecase.NewShipOrdersUsecase(orderRepo, orderUsecase),
		),
		payout:    payoutHandler,
		push:      pushHandler,
		flashSale: flashSaleHandler,
		health:    healthHandler,
		image:     imageHandler,
		mediaDir:  mediaDir,
	}, userRepo)

	host, _ := os.Hostname()
	fanoutWorker := usecase.NewNotificationFanoutWorker(
		notificationOutboxRepo,
		notificationRepo,
		sellerProfileRepo,
		productRepo,
		couponRepo,
		host+"-"+cfg.ServiceVersion,
	).WithObserver(metrics.RecordNotificationFanout).
		WithShopNews(repository.NewShopNewsRepository(mongoDB.Database),
			repository.NewNotificationPreferenceRepository(mongoDB.Database)).
		WithWorkObserver(observability.Workers{}).
		WithWishlistAudience(engagementRepo, flashSaleRepo, userRepo)
	reservationWorker := usecase.NewStockReservationExpiryWorker(
		stockReservationUsecase,
		cfg.ReservationSweepInterval,
	)
	restockAlertWorker := usecase.NewRestockAlertWorker(
		restockAlertUsecase.WithWorkObserver(observability.Workers{}), cfg.RestockAlertSweepInterval,
	)
	salesWorker := usecase.NewSalesProjectionWorker(
		productRepo, txManager, cfg.SalesProjectionInterval, observability.Workers{},
	)
	refundWorker := usecase.NewRefundReconciliationWorker(
		refundRepo,
		refundGateway,
		refundUsecase,
		txManager,
		host+"-"+cfg.ServiceVersion,
		cfg.RefundReconcileInterval,
		cfg.RefundReconcileLease,
	).WithObserver(metrics.RecordRefundReconciliation).WithWorkObserver(observability.Workers{})

	pointsRepo := repository.NewPointsRepository(mongoDB.Database)
	expiryReminders := usecase.NewExpiryReminderUsecase(
		repository.NewExpiryReminderRepository(mongoDB.Database), pointsRepo, couponWalletUsecase,
		pushPreferenceRepo, notificationRepo, observability.Workers{},
	)

	shipAlerts := usecase.NewShipAlertUsecase(
		repository.NewShipAlertRepository(mongoDB.Database), notificationRepo, observability.Workers{},
	)

	return &Application{
		Handler: router,
		Close: func() {
			closeSharedLimits()
			chatLive.close()
		},
		Workers: append([]func(context.Context){chatLive.run}, emailQueueWorkers(emailQueue)...),
		BackgroundWorkers: append([]func(context.Context){
			fanoutWorker.Run,
			reservationWorker.Run,
			restockAlertWorker.Run,
			usecase.NewStockAlertWorker(stockAlertUsecase, cfg.RestockAlertSweepInterval).Run,
			usecase.NewReviewReminderUsecase(
				repository.NewReviewReminderRepository(mongoDB.Database), pricedProducts, pushPreferenceRepo,
				notificationRepo, cfg.ReviewReminderDelay, observability.Workers{},
			).Run(cfg.RestockAlertSweepInterval),
			usecase.NewCartReminderUsecase(
				repository.NewCartReminderRepository(mongoDB.Database), pricedProducts, sellerProfileRepo,
				pushPreferenceRepo, notificationRepo, cfg.CartReminderDelay, observability.Workers{},
			).Run(cfg.RestockAlertSweepInterval),
			usecase.NewProductScheduleUsecase(
				productRepo, notificationOutboxRepo, txManager, observability.Workers{},
			).Run(cfg.RestockAlertSweepInterval),
			pointsUsecase.Run(cfg.RestockAlertSweepInterval),
			expiryReminders.RunPoints(cfg.RestockAlertSweepInterval),
			expiryReminders.RunVouchers(cfg.RestockAlertSweepInterval),
			shipAlerts.RunShops(cfg.RestockAlertSweepInterval),
			shipAlerts.RunCustomers(cfg.RestockAlertSweepInterval),
			salesWorker.Run,
			refundWorker.Run,
			mediaBackfill(cfg, imageUsecase),
			usecase.PayoutBackfill(payoutUsecase),
			usecase.NewOrderEmailWorker(usecase.NewOrderEmailDelivery(
				notificationRepo, userRepo, orderRepo, checkoutRequestRepo, pushPreferenceRepo,
				orderEmailSender, observability.Workers{},
			), cfg.OrderEmailInterval).Run,
		}, append(
			parcelWorkers(parcelTracker, repository.NewParcelRepository(mongoDB.Database), orderUsecase, cfg),
			pushWorkers(pushSender, notificationRepo, pushTokenRepo, pushPreferenceRepo, cfg)...,
		)...),
	}, nil
}

// newParcelTracker picks who is asked about shipped parcels; nil means
// sellers mark every order as delivered themselves.
func newParcelTracker(cfg config.Config) domain.ParcelTracker {
	if cfg.ParcelTracker == "fake" {
		return parcel.NewFake(cfg.ParcelFakeDelivery)
	}
	return nil
}

func parcelWorkers(
	tracker domain.ParcelTracker,
	parcels domain.ParcelRepository,
	orders *usecase.OrderUsecase,
	cfg config.Config,
) []func(context.Context) {
	if tracker == nil {
		return nil
	}
	return []func(context.Context){
		usecase.NewParcelTrackingWorker(parcels, tracker, orders, cfg.ParcelSweepInterval, observability.Workers{}).Run,
	}
}

// newPushSender picks the push provider; nil means pushes stay off.
func newPushSender(cfg config.Config) (domain.PushSender, error) {
	switch cfg.PushProvider {
	case "fcm":
		key, err := os.ReadFile(cfg.FCMCredentialsFile)
		if err != nil {
			return nil, fmt.Errorf("read FCM_CREDENTIALS_FILE: %w", err)
		}
		return push.NewFCMSender(context.Background(), cfg.FCMProjectID, key)
	case "log":
		return push.LogSender{}, nil
	default:
		return nil, nil
	}
}

// pushWorkers runs push delivery when a provider is configured. Without
// one, notifications stay pending; once a provider is added, those older
// than an hour are skipped rather than pushed late.
// loadShedExemptRoutes keep answering at the in-flight cap: health checks
// and metrics (an orchestrator must see the instance under load) and the
// long-lived chat streams, which have their own per-account cap.
var loadShedExemptRoutes = []string{
	"/healthz",
	"/readyz",
	"/metrics",
	"/api/v1/conversations/:id/events",
}

// imageUploadRoutes are the routes that accept image files: they enforce
// model.MaxImageUploadBytes themselves instead of the general body limit.
var imageUploadRoutes = []string{
	"/api/v1/users/me/profile-image",
	"/api/v1/products/:id/reviews/photos",
	"/api/v1/conversations/:id/photos",
	"/api/v1/seller/images",
}

func pushWorkers(
	sender domain.PushSender,
	queue domain.PushQueue,
	tokens domain.PushTokenRepository,
	preferences domain.NotificationPreferenceRepository,
	cfg config.Config,
) []func(context.Context) {
	if sender == nil {
		return nil
	}
	delivery := usecase.NewPushDelivery(queue, tokens, preferences, sender).
		WithWorkObserver(observability.Workers{})
	return []func(context.Context){usecase.NewPushWorker(delivery, cfg.PushSweepInterval).Run}
}

type routeHandlers struct {
	auth            *handler.AuthHandler
	twoFactor       *handler.TwoFactorHandler
	user            *handler.UserHandler
	address         *handler.AddressHandler
	account         *handler.AccountHandler
	accountDeletion *handler.AccountDeletionHandler
	privacy         *handler.PrivacyHandler
	product         *handler.ProductHandler
	productImport   *handler.ProductImportHandler
	recommendation  *handler.RecommendationHandler
	suggestion      *handler.SearchSuggestionHandler
	reviewReply     *handler.ReviewReplyHandler
	reviewVote      *handler.ReviewVoteHandler
	cart            *handler.CartHandler
	payment         *handler.PaymentHandler
	order           *handler.OrderHandler
	seller          *handler.SellerHandler
	sellerProfile   *handler.SellerProfileHandler
	marketplaceLink *handler.MarketplaceLinkHandler
	admin           *handler.AdminHandler
	adminSales      *handler.AdminSalesHandler
	contentReport   *handler.ContentReportHandler
	engagement      *handler.EngagementHandler
	coupon          *handler.CouponHandler
	couponWallet    *handler.CouponWalletHandler
	notification    *handler.NotificationHandler
	tabBadges       *handler.TabBadgesHandler
	support         *handler.SupportHandler
	refund          *handler.RefundHandler
	restockAlert    *handler.RestockAlertHandler
	stockAlert      *handler.StockAlertHandler
	session         *handler.SessionHandler
	quickReply      *handler.QuickReplyHandler
	chatAutoReply   *handler.ChatAutoReplyHandler
	shopSection     *handler.ShopSectionHandler
	bundle          *handler.BundleHandler
	points          *handler.PointsHandler
	shopNews        *handler.ShopNewsHandler
	wishlist        *handler.WishlistShareHandler
	shopCancel      *handler.ShopCancelHandler
	banner          *handler.HomeBannerHandler
	category        *handler.ProductCategoryHandler
	shopStaff       *handler.ShopStaffHandler
	staffAccess     middleware.ShopStaff
	productQuestion *handler.ProductQuestionHandler
	chat            *handler.ChatHandler
	returns         *handler.ReturnHandler
	receipt         *handler.ReceiptHandler
	sellerOrderFile *handler.SellerOrderFileHandler
	payout          *handler.PayoutHandler
	push            *handler.PushHandler
	flashSale       *handler.FlashSaleHandler
	health          *handler.HealthHandler
	image           *handler.ImageHandler
	// mediaDir is set when media is stored on local disk and served here.
	mediaDir string
}

func registerRoutes(
	router *gin.Engine,
	cfg config.Config,
	sharedLimits middleware.SharedBuckets,
	h routeHandlers,
	userRepo domain.UserRepository,
) {
	// Operational endpoints remain outside rate limiting.
	router.GET("/healthz", h.health.Live)
	router.GET("/readyz", h.health.Ready)
	router.GET("/metrics", metrics.Handler())
	router.GET("/.well-known/assetlinks.json", h.marketplaceLink.AssetLinks)
	router.GET(
		"/.well-known/apple-app-site-association",
		h.marketplaceLink.AppleAssociation,
	)
	router.GET("/apple-app-site-association", h.marketplaceLink.AppleAssociation)
	// Public share pages read the database for anyone with a link, so they
	// get the API's per-IP limit in a bucket of their own: crawlers following
	// shared links neither hit MongoDB unthrottled nor use up the API budget.
	sharePageLimit := middleware.NewRateLimiter(
		float64(cfg.RateLimitRPS),
		float64(cfg.RateLimitBurst),
	).WithShared(sharedLimits, "share-page").Middleware()
	router.GET("/products/:id", sharePageLimit, h.marketplaceLink.ProductPage)
	router.GET("/sellers/:seller", sharePageLimit, h.marketplaceLink.SellerPage)
	router.GET("/wishlists/:code", sharePageLimit, h.marketplaceLink.WishlistPage)
	if h.mediaDir != "" {
		registerLocalMedia(router, h.mediaDir)
	}

	rateLimiter := middleware.NewRateLimiter(
		float64(cfg.RateLimitRPS),
		float64(cfg.RateLimitBurst),
	).WithShared(sharedLimits, "ip")
	// Public, viewer-independent reads are cached briefly and carry ETags;
	// writes that change what they show empty the cache.
	// An account's own pages are never kept here, but an app that still has the
	// answer it was given hears that nothing changed instead of reading it again.
	unchanged := middleware.NewResponseCache(0, 0, nil).Cache()
	publicCache := middleware.NewResponseCache(cfg.PublicCacheTTL, cfg.PublicCacheMaxEntries,
		func(result string) { metrics.RecordCache("public_response", result) })
	cached := publicCache.Cache()
	api := router.Group("/api/v1", rateLimiter.Middleware(), publicCache.InvalidateOnWrite(
		"/api/v1/products", "/api/v1/sellers", "/api/v1/seller/", "/api/v1/admin/", "/api/v1/users/seller-",
	))
	authenticated := middleware.Authenticated(cfg.JWTSecret, userRepo)
	perAccount := perAccountLimit(cfg, sharedLimits)
	followLimit := userActionLimit(cfg, sharedLimits, "follow")
	couponQuoteLimit := userActionLimit(cfg, sharedLimits, "coupon-quote")
	auth := api.Group("/auth")
	auth.POST("/register", perAccount, h.auth.Register)
	auth.POST("/login", perAccount, h.auth.Login)
	auth.POST("/refresh", h.auth.Refresh)
	auth.POST("/logout", h.auth.Logout)
	auth.POST("/password/forgot", perAccount, h.account.ForgotPassword)
	auth.POST("/password/reset", perAccount, h.account.ResetPassword)
	api.POST("/payments/stripe/webhook", h.payment.StripeWebhook)
	api.POST(
		"/payments/mock/confirm",
		authenticated,
		h.payment.ConfirmMock,
	)

	api.POST("/reports", authenticated, userActionLimit(cfg, sharedLimits, "report"), h.contentReport.Create)

	users := api.Group("/users", authenticated)
	users.GET("/me", h.user.Me)
	users.PUT("/me", h.user.UpdateMe)
	users.GET("/me/badges", h.tabBadges.Get)
	users.GET("/me/points", h.points.Get)
	users.DELETE("/me", h.accountDeletion.DeleteMe)
	users.PUT("/me/password", h.auth.ChangePassword)
	users.GET("/me/two-factor", h.twoFactor.Status)
	users.POST("/me/two-factor/setup", perAccount, h.twoFactor.Setup)
	users.POST("/me/two-factor/enable", perAccount, h.twoFactor.Enable)
	users.POST("/me/two-factor/disable", perAccount, h.twoFactor.Disable)
	users.GET("/me/sessions", h.session.List)
	users.GET("/me/shop-staff", h.shopStaff.Mine)
	users.POST("/me/shop-staff/:id/accept", h.shopStaff.Accept)
	users.DELETE("/me/shop-staff/:id", h.shopStaff.Leave)
	sessionLimit := userActionLimit(cfg, sharedLimits, "sessions")
	users.DELETE("/me/sessions", sessionLimit, h.session.EndOthers)
	users.DELETE("/me/sessions/:id", sessionLimit, h.session.End)
	users.GET("/me/consents", h.privacy.Consents)
	users.POST("/me/profile-image", h.image.UploadProfileImage)
	users.PUT("/me/consents", h.privacy.UpdateConsents)
	users.GET("/me/export", h.privacy.Export)
	users.PUT("/me/push-tokens", h.push.RegisterDevice)
	users.DELETE("/me/push-tokens/:token", h.push.RemoveDevice)
	users.GET("/me/notification-preferences", h.push.Preferences)
	users.PUT("/me/notification-preferences", h.push.SavePreferences)
	users.POST("/me/email/verification", perAccount, h.account.RequestEmailVerification)
	users.POST("/me/email/verify", perAccount, h.account.VerifyEmail)
	users.POST("/me/email/change", perAccount, h.account.RequestEmailChange)
	users.POST("/me/email/change/confirm", perAccount, h.account.ConfirmEmailChange)
	users.GET("/me/addresses", h.address.List)
	users.POST("/me/addresses", h.address.Create)
	users.PUT("/me/addresses/:id", h.address.Update)
	users.DELETE("/me/addresses/:id", h.address.Delete)
	users.PUT("/me/addresses/:id/default", h.address.SetDefault)
	users.POST("/seller-apply", h.user.SellerApply)
	users.GET("/me/followed-sellers", h.sellerProfile.Followed)
	users.POST(
		"/seller-approve/:id",
		middleware.RequireRole("admin", userRepo),
		h.user.SellerApprove,
	)

	// Not cached: an admin reads the version to change from here.
	api.GET("/categories", h.category.List)
	api.GET("/banners", cached, h.banner.Showing)
	api.POST("/banners/views", authenticated, userActionLimit(cfg, sharedLimits, "banner-views"), h.banner.Count)
	api.GET("/flash-sales", cached, h.flashSale.Active)
	shopAccess := middleware.ShopAccess(userRepo, h.staffAccess)
	products := api.Group("/products")
	products.GET("", cached, h.product.List)
	products.GET("/:id/reviews", cached, h.engagement.Reviews)
	products.GET(
		"/:id/review-eligibility",
		authenticated,
		h.engagement.ReviewEligibility,
	)
	products.GET("/suggestions", cached, h.suggestion.Suggest)
	products.GET("/:id", cached, h.product.Detail)
	products.GET("/:id/related", cached, h.recommendation.Related)
	products.GET("/:id/bundles", cached, h.bundle.OfProduct)
	products.POST(
		"",
		authenticated,
		shopAccess,
		h.product.Create,
	)
	products.PUT(
		"/:id",
		authenticated,
		shopAccess,
		h.product.Update,
	)
	products.DELETE(
		"/:id",
		authenticated,
		shopAccess,
		h.product.Delete,
	)
	products.PUT(
		"/:id/reviews",
		authenticated,
		h.engagement.Review,
	)
	products.POST("/:id/reviews/photos", authenticated, h.engagement.UploadReviewPhoto)
	products.GET("/:id/reviews/helpful", authenticated, h.reviewVote.Mine)
	reviewVoteLimit := userActionLimit(cfg, sharedLimits, "review-vote")
	api.PUT("/reviews/:id/helpful", authenticated, reviewVoteLimit, h.reviewVote.Vote)
	api.DELETE("/reviews/:id/helpful", authenticated, reviewVoteLimit, h.reviewVote.Withdraw)
	products.GET("/:id/restock-alert", authenticated, h.restockAlert.Status)
	products.PUT("/:id/restock-alert", authenticated, h.restockAlert.Subscribe)
	products.DELETE("/:id/restock-alert", authenticated, h.restockAlert.Unsubscribe)
	products.GET("/:id/questions", cached, h.productQuestion.List)
	products.POST("/:id/questions", authenticated, h.productQuestion.Ask)

	sellers := api.Group("/sellers")
	sellers.GET("", cached, h.sellerProfile.List)
	sellers.GET("/:seller", cached, h.sellerProfile.Profile)
	sellers.GET("/:seller/products", cached, h.sellerProfile.Products)
	sellers.GET("/:seller/vouchers", cached, h.sellerProfile.Vouchers)
	sellers.GET("/:seller/news", cached, h.shopNews.OfShop)
	sellers.GET("/:seller/sections", cached, h.shopSection.OfShop)
	sellers.GET(
		"/:seller/follow-status",
		authenticated,
		h.sellerProfile.FollowStatus,
	)
	sellers.PUT(
		"/:seller/follow",
		authenticated,
		followLimit,
		h.sellerProfile.Follow,
	)
	sellers.DELETE(
		"/:seller/follow",
		authenticated,
		followLimit,
		h.sellerProfile.Unfollow,
	)
	sellers.PATCH(
		"/:seller/follow/notifications",
		authenticated,
		followLimit,
		h.sellerProfile.SetNotifications,
	)

	cart := api.Group("/cart", authenticated)
	cart.GET("", h.cart.Get)
	cart.POST("/add", h.cart.Add)
	cart.PUT("/update", h.cart.Update)
	cart.DELETE("/remove/:product_id", h.cart.Remove)
	cart.DELETE("/clear", h.cart.Clear)
	cart.POST("/save-for-later", h.cart.SaveForLater)
	cart.POST("/move-to-cart", h.cart.MoveToCart)
	cart.DELETE("/saved/:product_id", h.cart.RemoveSaved)
	cart.POST("/shipping-quote", h.cart.ShippingQuote)
	cart.POST("/checkout", h.cart.Checkout)
	cart.POST("/buy-now", h.cart.BuyNow)

	orders := api.Group("/orders", authenticated)
	orders.GET("", unchanged, h.order.CustomerOrders)
	orders.GET("/:id/checkout-status", h.order.CustomerCheckoutStatus)
	orders.GET("/:id/receipt", h.receipt.CustomerReceipt)
	orders.GET("/:id", unchanged, h.order.CustomerOrder)
	orders.POST("/:id/refund-requests", h.refund.Create)
	orders.POST("/:id/payment", h.payment.RetryOrderPayment)
	orders.POST("/:id/cancel", h.payment.CancelOrder)
	orders.POST("/:id/buy-again", h.cart.BuyAgain)
	orders.POST("/:id/received", h.order.ConfirmReceived)
	orders.PUT("/:id/shipping-address", userActionLimit(cfg, sharedLimits, "order_address"), h.order.ChangeAddress)
	returnLimit := userActionLimit(cfg, sharedLimits, "returns")
	orders.POST("/:id/returns", returnLimit, h.returns.Request)
	returns := api.Group("/returns", authenticated)
	returns.GET("", h.returns.CustomerList)
	returns.POST("/:id/cancel", returnLimit, h.returns.Cancel)
	returns.POST("/:id/photos", returnLimit, h.returns.AddPhoto)
	returns.POST("/:id/shipped", returnLimit, h.returns.ShipBack)

	refunds := api.Group("/refund-requests", authenticated)
	refunds.GET("", h.refund.CustomerRequests)

	wishlistShareLimit := userActionLimit(cfg, sharedLimits, "wishlist-share")
	users.GET("/me/wishlist-share", h.wishlist.Get)
	users.PUT("/me/wishlist-share", wishlistShareLimit, h.wishlist.Start)
	users.DELETE("/me/wishlist-share", wishlistShareLimit, h.wishlist.Stop)
	api.GET("/wishlists/:code", h.wishlist.Shared)

	wishlist := api.Group("/wishlist", authenticated)
	wishlist.GET("", h.engagement.Wishlist)
	wishlist.GET("/:product_id", h.engagement.WishlistStatus)
	wishlist.PUT("/:product_id", h.engagement.AddWishlist)
	wishlist.DELETE("/:product_id", h.engagement.RemoveWishlist)

	api.GET("/recommendations", authenticated, h.recommendation.ForUser)
	recent := api.Group("/recently-viewed", authenticated)
	recent.GET("", h.engagement.RecentlyViewed)
	recent.PUT("/:product_id", h.engagement.RecordView)

	promotions := api.Group("/promotions", authenticated, couponQuoteLimit)
	promotions.POST("/quote", h.coupon.Quote)
	promotions.POST("/stack-quote", h.coupon.StackQuote)
	promotions.POST("/suggestion", h.couponWallet.Suggest)

	vouchers := api.Group("/users/me/vouchers", authenticated)
	voucherLimit := userActionLimit(cfg, sharedLimits, "vouchers")
	vouchers.GET("", h.couponWallet.List)
	vouchers.PUT("/:id", voucherLimit, h.couponWallet.Save)
	vouchers.DELETE("/:id", voucherLimit, h.couponWallet.Remove)

	// Chat messages share the per-user action limit (their own bucket), so
	// one account cannot flood a shop from many addresses.
	chatLimit := userActionLimit(cfg, sharedLimits, "chat")
	shopChat := middleware.ShopChatAccess(h.staffAccess)
	conversations := api.Group("/conversations", authenticated)
	conversations.GET("", h.chat.CustomerConversations)
	conversations.GET("/unread", h.chat.CustomerUnread)
	conversations.POST("", chatLimit, h.chat.Start)
	conversations.GET("/:id/messages", shopChat, h.chat.Messages)
	conversations.GET("/:id/events", shopChat, h.chat.Events)
	conversations.POST("/:id/messages", chatLimit, shopChat, h.chat.Send)
	conversations.POST("/:id/photos", chatLimit, shopChat, h.chat.SendPhoto)
	conversations.PUT("/:id/block", shopChat, h.chat.Block)
	conversations.DELETE("/:id/block", shopChat, h.chat.Unblock)

	notifications := api.Group("/notifications", authenticated)
	notifications.GET("", h.notification.List)
	notifications.PUT("/read-all", h.notification.MarkAllRead)
	notifications.PUT("/:id/read", h.notification.MarkRead)

	support := api.Group("/support", authenticated)
	support.GET("/tickets", h.support.CustomerTickets)
	support.POST("/tickets", h.support.Create)
	support.POST("/tickets/:id/messages", h.support.CustomerReply)
	support.POST("/tickets/:id/photos", userActionLimit(cfg, sharedLimits, "support_photos"), h.support.CustomerPhoto)

	seller := api.Group(
		"/seller",
		authenticated,
		shopAccess,
	)
	// Staff get only what middleware.StaffRoutes lists.
	seller.GET("/staff", h.shopStaff.List)
	seller.POST("/staff", userActionLimit(cfg, sharedLimits, "staff-invite"), h.shopStaff.Invite)
	seller.PUT("/staff/:id", h.shopStaff.SetPermissions)
	seller.DELETE("/staff/:id", h.shopStaff.Remove)
	seller.GET("/staff-activity", h.shopStaff.Activity)
	seller.GET("/products", h.seller.Products)
	seller.GET("/products/:id", h.product.Own)
	seller.POST("/products/:id/copy", h.product.Copy)
	seller.PUT("/products/:id/hidden", h.product.Hide)
	seller.DELETE("/products/:id/hidden", h.product.Show)
	seller.POST("/images", h.image.UploadProductImage)
	seller.POST("/products/change", h.product.ChangeMany)
	productFileLimit := userActionLimit(cfg, sharedLimits, "product-import")
	seller.POST("/products/import", productFileLimit, h.productImport.Import)
	seller.GET("/products/export", productFileLimit, h.productImport.Export)
	seller.POST("/products/update-file", productFileLimit, h.productImport.Update)
	seller.GET("/orders", h.seller.Orders)
	orderFileLimit := userActionLimit(cfg, sharedLimits, "order-files")
	seller.GET("/orders/export", orderFileLimit, h.sellerOrderFile.Export)
	seller.GET("/orders/to-ship", h.sellerOrderFile.Waiting)
	seller.GET("/orders/ship-file", orderFileLimit, h.sellerOrderFile.ShipFile)
	seller.POST("/orders/ship", orderFileLimit, h.sellerOrderFile.Ship)
	seller.GET("/orders/:id/packing-slip", orderFileLimit, h.sellerOrderFile.PackingSlip)
	seller.GET("/inventory-movements", h.seller.InventoryMovements)
	seller.GET("/restock-demand", h.restockAlert.SellerDemand)
	seller.GET("/stock-forecast", h.seller.StockForecast)
	seller.GET("/stock-alerts", h.stockAlert.List)
	seller.PUT("/products/:id/quantity-discount", h.product.SetQuantityDiscount)
	seller.DELETE("/products/:id/quantity-discount", h.product.RemoveQuantityDiscount)
	seller.PUT("/products/:id/stock-alert", h.stockAlert.Set)
	seller.DELETE("/products/:id/stock-alert", h.stockAlert.Remove)
	seller.GET("/questions", h.productQuestion.SellerInbox)
	seller.GET("/returns", h.returns.SellerList)
	seller.POST("/returns/:id/approve", h.returns.Approve)
	seller.POST("/returns/:id/reject", h.returns.Reject)
	seller.POST("/returns/:id/received", h.returns.Receive)
	seller.POST("/returns/:id/replacement", h.returns.ShipReplacement)
	seller.POST("/returns/:id/restock", h.returns.Restock)
	seller.GET("/bundles", h.bundle.Mine)
	seller.POST("/bundles", h.bundle.Create)
	seller.DELETE("/bundles/:id", h.bundle.Remove)
	seller.GET("/shop-sections", h.shopSection.Mine)
	seller.PUT("/shop-sections", h.shopSection.Save)
	seller.GET("/news", h.shopNews.Mine)
	seller.POST("/news", h.shopNews.Send)
	seller.DELETE("/news/:id", h.shopNews.Remove)
	seller.GET("/chat-auto-reply", h.chatAutoReply.Get)
	seller.PUT("/chat-auto-reply", h.chatAutoReply.Save)
	seller.GET("/quick-replies", h.quickReply.List)
	seller.PUT("/quick-replies", h.quickReply.Save)
	seller.GET("/conversations", h.chat.SellerConversations)
	seller.GET("/conversations/unread", h.chat.SellerUnread)
	seller.GET("/flash-sales", h.flashSale.SellerList)
	seller.GET("/payouts/summary", h.payout.SellerSummary)
	seller.GET("/payouts/ledger", h.payout.SellerLedger)
	seller.GET("/payout-account", h.payout.SellerAccount)
	seller.PUT("/payout-account", h.payout.SaveSellerAccount)
	seller.POST("/flash-sales", h.flashSale.SellerCreate)
	seller.POST("/flash-sales/:id/cancel", h.flashSale.SellerCancel)
	seller.PUT("/questions/:id/answer", h.productQuestion.Answer)
	seller.GET("/reviews", h.reviewReply.Inbox)
	seller.PUT("/reviews/:id/reply", h.reviewReply.Reply)
	seller.DELETE("/reviews/:id/reply", h.reviewReply.Remove)
	seller.PUT("/orders/:id/fulfillment", h.order.UpdateFulfillment)
	seller.POST("/orders/:id/cancel", h.shopCancel.Cancel)
	seller.GET("/parcel-carriers", h.order.ParcelCarriers)
	seller.GET("/stats", h.seller.Stats)
	seller.GET("/analytics", h.seller.Analytics)
	seller.GET("/profile", h.sellerProfile.MyProfile)
	seller.PUT("/profile", h.sellerProfile.UpdateMine)
	seller.PUT("/holiday", h.sellerProfile.SetHoliday)
	seller.DELETE("/holiday", h.sellerProfile.EndHoliday)
	seller.GET("/coupons", h.coupon.SellerList)
	seller.POST("/coupons", h.coupon.SellerCreate)
	seller.PATCH("/coupons/:id/status", h.coupon.SellerUpdateStatus)

	admin := api.Group(
		"/admin",
		authenticated,
		middleware.RequireRole("admin", userRepo),
	)
	admin.GET("/stats", h.admin.Stats)
	admin.GET("/users", h.admin.Users)
	admin.GET("/products", h.admin.Products)
	admin.GET("/orders", h.admin.Orders)
	admin.GET("/operations/summary", h.admin.OperationsSummary)
	admin.GET("/sales", h.adminSales.Report)
	admin.GET("/reports", h.admin.Reports)
	admin.GET("/returns", h.returns.AdminList)
	admin.POST("/reports/:type/:id/dismiss", h.admin.DismissReports)
	admin.DELETE("/reviews/:id", h.admin.DeleteReview)
	admin.DELETE("/reviews/:id/photos", h.admin.DeleteReviewPhoto)
	admin.DELETE("/reviews/:id/reply", h.admin.DeleteReviewReply)
	admin.GET("/operations/orders", h.admin.OperationOrders)
	admin.GET("/operations/reservations", h.admin.ReservationIssues)
	admin.POST("/operations/reservations/:checkout_id/reconcile", h.admin.ReconcileReservation)
	admin.GET("/operations/outbox", h.admin.OutboxEvents)
	admin.POST("/operations/outbox/:id/replay", h.admin.ReplayOutboxEvent)
	admin.GET("/coupons/:id/redemptions", h.admin.CouponRedemptions)
	admin.GET("/audit-logs", h.admin.AuditLogs)
	admin.POST(
		"/admin-accounts",
		middleware.RequireRole("admin_manager", userRepo),
		h.admin.CreateAdminAccount,
	)
	// The manager re-enters their password, so password guesses share the
	// per-account limit of the sign-in endpoints.
	admin.PUT(
		"/admin-accounts/:id/access",
		middleware.RequireRole("admin_manager", userRepo),
		perAccount,
		h.admin.ChangeAdminAccess,
	)
	admin.POST(
		"/admin-accounts/:id/two-factor/reset",
		middleware.RequireRole("admin_manager", userRepo),
		perAccount,
		h.twoFactor.Reset,
	)
	admin.PUT("/seller-applications/:id/approve", h.admin.ApproveSeller)
	admin.PUT("/categories", h.category.Save)
	admin.GET("/banners", h.banner.List)
	admin.PUT("/banners", h.banner.Save)
	admin.POST("/banners/image", h.banner.UploadImage)
	admin.PUT("/users/:id/ban", h.admin.SetUserBanned)
	admin.DELETE("/products/:id", h.admin.DeleteProduct)
	admin.GET("/questions", h.productQuestion.AdminList)
	admin.GET("/flash-sales", h.flashSale.AdminList)
	admin.GET("/payouts/balances", h.payout.AdminBalances)
	admin.GET("/payouts", h.payout.AdminPayouts)
	admin.POST("/payouts", h.payout.RecordPayout)
	admin.GET("/sellers/:id/payout-account", h.payout.AdminAccount)
	admin.POST("/flash-sales/:id/cancel", h.admin.CancelFlashSale)
	admin.DELETE("/questions/:id", h.admin.DeleteQuestion)
	admin.DELETE("/chat-messages/:id", h.admin.DeleteChatMessage)
	admin.DELETE("/shop-news/:id", h.admin.DeleteShopNews)
	admin.GET("/coupons", h.coupon.List)
	admin.POST("/coupons", h.coupon.Create)
	admin.PATCH("/coupons/:id/status", h.coupon.UpdateStatus)
	admin.GET("/support/tickets", h.support.AdminTickets)
	admin.POST("/support/tickets/:id/messages", h.support.AdminReply)
	admin.PUT("/support/tickets/:id/status", h.support.UpdateStatus)
	admin.GET("/refund-requests", h.refund.AdminRequests)
	admin.PUT("/refund-requests/:id", h.refund.Resolve)
	admin.POST("/refund-requests/:id/reconcile", h.refund.Reconcile)
}

// emailQueueWorkers runs the email queue's delivery, when there is a queue.
func emailQueueWorkers(queue *email.QueuedSender) []func(context.Context) {
	if queue == nil {
		return nil
	}
	return []func(context.Context){queue.Run}
}

// newEmailSender picks the configured adapter. Config validation already
// rejects unknown providers and the log provider in production.
func newEmailSender(cfg config.Config) domain.EmailSender {
	if cfg.EmailProvider == "smtp" {
		return &email.SMTPSender{
			Host: cfg.SMTPHost, Port: cfg.SMTPPort,
			Username: cfg.SMTPUsername, Password: cfg.SMTPPassword,
			From: cfg.EmailFrom,
		}
	}
	return email.LogSender{}
}

// perAccountLimit limits sign-in, registration and emailed-code requests per
// email (or signed-in user) across all client IPs. It is a no-op when
// AUTH_ACCOUNT_RATE_LIMIT_PER_HOUR is 0.
func perAccountLimit(cfg config.Config, shared middleware.SharedBuckets) gin.HandlerFunc {
	if cfg.AuthAccountRatePerHour <= 0 {
		return func(c *gin.Context) { c.Next() }
	}
	burst := max(cfg.AuthAccountRateBurst, 1)
	return middleware.NewRateLimiter(float64(cfg.AuthAccountRatePerHour)/3600, float64(burst)).
		WithShared(shared, "account").
		PerAccountLimit()
}

// userActionLimit limits one group of signed-in actions per account across
// all client IPs; name keeps each group's buckets apart. It is a no-op when
// USER_ACTION_RATE_LIMIT_PER_HOUR is 0.
func userActionLimit(cfg config.Config, shared middleware.SharedBuckets, name string) gin.HandlerFunc {
	if cfg.UserActionRatePerHour <= 0 {
		return func(c *gin.Context) { c.Next() }
	}
	burst := max(cfg.UserActionRateBurst, 1)
	return middleware.NewRateLimiter(float64(cfg.UserActionRatePerHour)/3600, float64(burst)).
		WithShared(shared, "user-action:"+name).
		PerUserLimit()
}
