package config

import (
	"log/slog"
	"net/mail"
	"net/url"
	"os"
	"regexp"
	"strconv"
	"strings"
	"time"
)

type Config struct {
	AppEnv string
	// AppRole picks what this process runs: "all" (default: HTTP and every
	// worker), "api" (HTTP and the process-local helpers: chat streams, the
	// email queue) or "worker" (adds the database pollers: notification
	// fanout, reservation expiry, restock alerts, refund reconciliation, push,
	// backfills). Scale "api" replicas behind a load balancer and run one
	// "worker".
	AppRole      string
	MongoURI     string
	MongoDB      string
	JWTSecret    string
	Port         string
	MongoMaxPool uint64
	MongoMinPool uint64
	// MongoDB commands at least this slow are logged (0 turns it off).
	MongoSlowCommand time.Duration
	// MongoDB client tuning: wire compressors (snappy, zstd, zlib; empty sends
	// uncompressed), how long a pooled connection may sit idle, how many
	// connections may be opened at once, and the client-wide operation
	// timeout. With a timeout set the driver sends each command's remaining
	// time as maxTimeMS, so the server stops work a request gave up on.
	MongoCompressors      []string
	MongoMaxConnIdle      time.Duration
	MongoMaxConnecting    uint64
	MongoOperationTimeout time.Duration
	// ReportRequestTimeout replaces RequestTimeout for the admin reports and for
	// shipping many orders
	// (sales), which aggregate a whole date range.
	ReportRequestTimeout time.Duration
	RequestTimeout       time.Duration
	// HTTP server limits. ReadTimeout covers reading a whole request (image
	// uploads on slow networks included); WriteTimeout bounds writing the
	// response (the chat event stream lifts it for itself); IdleTimeout
	// closes keep-alive connections left unused.
	HTTPReadTimeout  time.Duration
	HTTPWriteTimeout time.Duration
	HTTPIdleTimeout  time.Duration
	MaxHeaderBytes   int
	// Largest request body accepted outside the image uploads, which keep
	// their own larger limit; bigger bodies get 413 payload_too_large.
	RequestBodyLimit int64
	// Gzip JSON and text responses for clients that accept it.
	ResponseGzip bool
	// Load shedding: at most MaxInFlightRequests requests are worked on at
	// once; a request that finds no slot within LoadShedWait gets 503
	// overloaded. 0 turns shedding off.
	MaxInFlightRequests int
	LoadShedWait        time.Duration
	// Public GET responses (catalog, product, storefronts, running flash
	// sales) are kept for PublicCacheTTL, at most PublicCacheMaxEntries of
	// them, and carry ETags; 0 keeps only the ETags. FlashSaleCacheTTL is how
	// long the running-sales snapshot behind shopper prices lives; 0 queries
	// every time.
	PublicCacheTTL        time.Duration
	PublicCacheMaxEntries int
	FlashSaleCacheTTL     time.Duration
	RateLimitRPS          int
	RateLimitBurst        int
	// Per-account limit on auth and emailed-code requests (sign-in,
	// registration, password reset, email verification). 0 disables it.
	AuthAccountRatePerHour int
	AuthAccountRateBurst   int
	// Per-account limit on abuse-prone signed-in actions (follow toggles,
	// coupon quotes); each action group has its own bucket. 0 disables it.
	UserActionRatePerHour int
	UserActionRateBurst   int
	// Redis URL that makes the IP and per-account limits shared by every API
	// instance; empty keeps them per instance.
	RateLimitRedisURL string
	// Redis URL that shares chat events between API instances, so a reply
	// reaches a chat open on another instance; empty uses RateLimitRedisURL,
	// and with neither, events stay within one instance.
	ChatEventsRedisURL       string
	AccessTokenTTL           time.Duration
	RefreshTokenTTL          time.Duration
	CheckoutReservationTTL   time.Duration
	ReservationRetention     time.Duration
	ReservationSweepInterval time.Duration
	// RestockAlertSweepInterval is also how often sellers' low-stock limits are
	// checked. It is how often waiting back-in-stock alerts
	// are checked against product stock.
	RestockAlertSweepInterval time.Duration
	// ReviewReminderDelay is how long after delivery a customer is asked for a
	// review.
	ReviewReminderDelay time.Duration
	// CartReminderDelay is how long a cart is left alone before its customer
	// is reminded of it.
	CartReminderDelay time.Duration
	// PointsDelay is how long after delivery an order's loyalty points are
	// given: the days for returns, and never less in production.
	PointsDelay time.Duration
	// ParcelTracker is "none" (default; sellers mark orders delivered) or
	// "fake" (development: "Demo Express" parcels arrive by themselves
	// ParcelFakeDelivery after shipping).
	ParcelTracker       string
	ParcelSweepInterval time.Duration
	ParcelFakeDelivery  time.Duration
	// SalesProjectionInterval is how often paid sales are added to the
	// products' sold_count (the popularity sort).
	SalesProjectionInterval time.Duration
	PaymentEventRetention   time.Duration
	RefundReconcileInterval time.Duration
	RefundReconcileLease    time.Duration
	SeedDemoData            bool
	// SeedDemoCatalog fills an empty development database with a demo store
	// (products, orders, coupons) through the use cases. Needs SeedDemoData
	// and the mock payment provider.
	SeedDemoCatalog      bool
	AllowedOrigins       []string
	PaymentProvider      string
	StripeSecretKey      string
	StripePublishableKey string
	StripeWebhookSecret  string
	// LogLevel is the lowest level written to the log.
	LogLevel                  slog.Level
	ServiceName               string
	ServiceVersion            string
	OTLPTracesEndpoint        string
	TraceSampleRatio          float64
	MarketplaceBaseURL        string
	AndroidAppID              string
	AndroidSHA256Fingerprints []string
	AppleAppID                string
	// PushProvider is "none" (default), "log" (development: pushes go to the
	// API log) or "fcm" (Firebase Cloud Messaging HTTP v1).
	PushProvider       string
	FCMProjectID       string
	FCMCredentialsFile string
	PushSweepInterval  time.Duration
	// OrderEmailInterval is how often waiting order emails are sent.
	OrderEmailInterval time.Duration
	// PlatformCommissionBPS is the marketplace commission on a delivered
	// order's items, in basis points (500 = 5%). PayoutHoldDays is how long
	// a sale stays pending before it can be paid out.
	PlatformCommissionBPS int
	PayoutHoldDays        int
	// EmailProvider is "log" (development: codes go to the API log) or "smtp".
	EmailProvider string
	SMTPHost      string
	SMTPPort      int
	SMTPUsername  string
	SMTPPassword  string
	EmailFrom     string
	// Emails leave the request through an in-memory queue of this size
	// (0 sends in the request) delivered by EmailQueueWorkers workers.
	EmailQueueSize    int
	EmailQueueWorkers int
	// MediaStorage is "local" (files under MediaLocalDir, served at /media)
	// or "s3" (an S3-compatible bucket read through MediaPublicBaseURL).
	MediaStorage       string
	MediaLocalDir      string
	MediaPublicBaseURL string
	MediaS3Endpoint    string
	MediaS3Region      string
	MediaS3Bucket      string
	MediaS3AccessKey   string
	MediaS3SecretKey   string
	MediaS3UseSSL      bool
	// MediaBackfill moves base64 images still stored in documents to media
	// storage once at startup.
	MediaBackfill bool
}

// pointsDelayDays is as long as orders can be returned (model.ReturnWindow).
const pointsDelayDays = 14

// defaultInsecureSecret is the built-in dev secret. Signing production tokens
// with it would let anyone forge a valid JWT, so validate() refuses to boot a
// prod build that still uses it.
const defaultInsecureSecret = "supersecretkey"

var androidFingerprintPattern = regexp.MustCompile(
	`^(?:[0-9A-Fa-f]{2}:){31}[0-9A-Fa-f]{2}$`,
)

func Load() Config {
	cfg := Config{
		AppEnv:                 getEnv("APP_ENV", "dev"),
		MongoURI:               getEnv("MONGO_URI", "mongodb://localhost:27017"),
		MongoDB:                getEnv("MONGO_DB", "ecommerce"),
		JWTSecret:              getEnv("JWT_SECRET", defaultInsecureSecret),
		Port:                   getEnv("PORT", "8080"),
		MongoMaxPool:           getEnvUint("MONGO_MAX_POOL_SIZE", 100),
		MongoMinPool:           getEnvUint("MONGO_MIN_POOL_SIZE", 5),
		MongoSlowCommand:       time.Duration(getEnvInt("MONGO_SLOW_COMMAND_MS", 100)) * time.Millisecond,
		AppRole:                strings.ToLower(getEnv("APP_ROLE", "all")),
		MongoCompressors:       mongoCompressors(getEnvList("MONGO_COMPRESSORS", []string{"snappy"})),
		MongoMaxConnIdle:       time.Duration(getEnvInt("MONGO_MAX_CONN_IDLE_SECONDS", 300)) * time.Second,
		MongoMaxConnecting:     getEnvUint("MONGO_MAX_CONNECTING", 4),
		MongoOperationTimeout:  time.Duration(getEnvInt("MONGO_OPERATION_TIMEOUT_SECONDS", 30)) * time.Second,
		ReportRequestTimeout:   time.Duration(getEnvInt("REPORT_REQUEST_TIMEOUT_SECONDS", 30)) * time.Second,
		RequestTimeout:         time.Duration(getEnvInt("REQUEST_TIMEOUT_SECONDS", 15)) * time.Second,
		HTTPReadTimeout:        time.Duration(getEnvInt("HTTP_READ_TIMEOUT_SECONDS", 60)) * time.Second,
		HTTPIdleTimeout:        time.Duration(getEnvInt("HTTP_IDLE_TIMEOUT_SECONDS", 120)) * time.Second,
		MaxHeaderBytes:         getEnvInt("HTTP_MAX_HEADER_BYTES", 1<<20),
		RequestBodyLimit:       int64(getEnvInt("REQUEST_BODY_LIMIT_BYTES", 1<<20)),
		ResponseGzip:           getEnvBool("RESPONSE_GZIP", true),
		MaxInFlightRequests:    getEnvInt("MAX_IN_FLIGHT_REQUESTS", 200),
		LoadShedWait:           time.Duration(getEnvInt("LOAD_SHED_WAIT_MS", 200)) * time.Millisecond,
		PublicCacheTTL:         time.Duration(getEnvInt("PUBLIC_CACHE_TTL_MS", 5000)) * time.Millisecond,
		PublicCacheMaxEntries:  getEnvInt("PUBLIC_CACHE_MAX_ENTRIES", 2000),
		FlashSaleCacheTTL:      time.Duration(getEnvInt("FLASH_SALE_CACHE_TTL_MS", 3000)) * time.Millisecond,
		RateLimitRPS:           getEnvInt("RATE_LIMIT_RPS", 20),
		RateLimitBurst:         getEnvInt("RATE_LIMIT_BURST", 40),
		AuthAccountRatePerHour: getEnvInt("AUTH_ACCOUNT_RATE_LIMIT_PER_HOUR", 20),
		AuthAccountRateBurst:   getEnvInt("AUTH_ACCOUNT_RATE_LIMIT_BURST", 10),
		UserActionRatePerHour:  getEnvInt("USER_ACTION_RATE_LIMIT_PER_HOUR", 120),
		UserActionRateBurst:    getEnvInt("USER_ACTION_RATE_LIMIT_BURST", 20),
		RateLimitRedisURL:      getEnv("RATE_LIMIT_REDIS_URL", ""),
		ChatEventsRedisURL:     getEnv("CHAT_EVENTS_REDIS_URL", getEnv("RATE_LIMIT_REDIS_URL", "")),
		// Short-lived access token: the client silently refreshes it on 401
		// using the long-lived refresh token, so a leaked access token is only
		// useful for ~15 minutes.
		AccessTokenTTL:            time.Duration(getEnvInt("ACCESS_TOKEN_TTL_MINUTES", 15)) * time.Minute,
		RefreshTokenTTL:           time.Duration(getEnvInt("REFRESH_TOKEN_TTL_HOURS", 720)) * time.Hour,
		CheckoutReservationTTL:    time.Duration(getEnvInt("CHECKOUT_RESERVATION_TTL_MINUTES", 15)) * time.Minute,
		ReservationRetention:      time.Duration(getEnvInt("STOCK_RESERVATION_RETENTION_HOURS", 720)) * time.Hour,
		ReservationSweepInterval:  time.Duration(getEnvInt("STOCK_RESERVATION_SWEEP_SECONDS", 15)) * time.Second,
		RestockAlertSweepInterval: time.Duration(getEnvInt("RESTOCK_ALERT_SWEEP_SECONDS", 30)) * time.Second,
		ReviewReminderDelay:       time.Duration(getEnvInt("REVIEW_REMINDER_DELAY_MINUTES", 3*24*60)) * time.Minute,
		PointsDelay:               time.Duration(getEnvInt("POINTS_DELAY_MINUTES", pointsDelayDays*24*60)) * time.Minute,
		CartReminderDelay:         time.Duration(getEnvInt("CART_REMINDER_DELAY_MINUTES", 3*24*60)) * time.Minute,
		ParcelTracker:             getEnv("PARCEL_TRACKER", "none"),
		ParcelSweepInterval:       time.Duration(getEnvInt("PARCEL_SWEEP_SECONDS", 30)) * time.Second,
		ParcelFakeDelivery:        time.Duration(getEnvInt("PARCEL_FAKE_DELIVERY_SECONDS", 120)) * time.Second,
		SalesProjectionInterval:   time.Duration(getEnvInt("SALES_PROJECTION_SWEEP_SECONDS", 5)) * time.Second,
		PaymentEventRetention:     time.Duration(getEnvInt("PAYMENT_EVENT_RETENTION_HOURS", 2160)) * time.Hour,
		RefundReconcileInterval:   time.Duration(getEnvInt("REFUND_RECONCILE_INTERVAL_SECONDS", 15)) * time.Second,
		RefundReconcileLease:      time.Duration(getEnvInt("REFUND_RECONCILE_LEASE_SECONDS", 60)) * time.Second,
		SeedDemoData:              getEnvBool("SEED_DEMO_DATA", false),
		SeedDemoCatalog:           getEnvBool("SEED_DEMO_CATALOG", false),
		PaymentProvider:           getEnv("PAYMENT_PROVIDER", "mock"),
		StripeSecretKey:           getEnv("STRIPE_SECRET_KEY", ""),
		StripePublishableKey:      getEnv("STRIPE_PUBLISHABLE_KEY", ""),
		StripeWebhookSecret:       getEnv("STRIPE_WEBHOOK_SECRET", ""),
		LogLevel:                  getEnvLogLevel("LOG_LEVEL", slog.LevelInfo),
		ServiceName:               getEnv("OTEL_SERVICE_NAME", "ecommerce-backend"),
		ServiceVersion:            getEnv("APP_VERSION", "dev"),
		OTLPTracesEndpoint:        getEnv("OTEL_EXPORTER_OTLP_TRACES_ENDPOINT", ""),
		TraceSampleRatio:          getEnvFloat("OTEL_TRACES_SAMPLER_ARG", 0.1),
		MarketplaceBaseURL:        getEnv("MARKETPLACE_BASE_URL", "http://localhost:8080"),
		AndroidAppID:              getEnv("ANDROID_APP_ID", ""),
		AndroidSHA256Fingerprints: getEnvList(
			"ANDROID_SHA256_CERT_FINGERPRINTS", nil,
		),
		AppleAppID: getEnv("APPLE_APP_ID", ""),
		AllowedOrigins: getEnvList("CORS_ALLOWED_ORIGINS", []string{
			"http://localhost:8082",
			"http://127.0.0.1:8082",
			"http://localhost:4200",
			"http://127.0.0.1:4200",
		}),
		PushProvider:          getEnv("PUSH_PROVIDER", "none"),
		FCMProjectID:          getEnv("FCM_PROJECT_ID", ""),
		FCMCredentialsFile:    getEnv("FCM_CREDENTIALS_FILE", ""),
		PushSweepInterval:     time.Duration(getEnvInt("PUSH_SWEEP_SECONDS", 2)) * time.Second,
		OrderEmailInterval:    time.Duration(getEnvInt("ORDER_EMAIL_SWEEP_SECONDS", 5)) * time.Second,
		PlatformCommissionBPS: getEnvInt("PLATFORM_COMMISSION_BPS", 500),
		PayoutHoldDays:        getEnvInt("PAYOUT_HOLD_DAYS", 7),
		EmailProvider:         getEnv("EMAIL_PROVIDER", "log"),
		SMTPHost:              getEnv("SMTP_HOST", ""),
		SMTPPort:              getEnvInt("SMTP_PORT", 587),
		SMTPUsername:          getEnv("SMTP_USERNAME", ""),
		SMTPPassword:          getEnv("SMTP_PASSWORD", ""),
		EmailFrom:             getEnv("EMAIL_FROM", "Marketplace <no-reply@localhost>"),
		EmailQueueSize:        getEnvInt("EMAIL_QUEUE_SIZE", 1000),
		EmailQueueWorkers:     getEnvInt("EMAIL_QUEUE_WORKERS", 2),
		MediaStorage:          getEnv("MEDIA_STORAGE", "local"),
		MediaLocalDir:         getEnv("MEDIA_LOCAL_DIR", "data/media"),
		MediaPublicBaseURL:    getEnv("MEDIA_PUBLIC_BASE_URL", ""),
		MediaS3Endpoint:       getEnv("MEDIA_S3_ENDPOINT", ""),
		MediaS3Region:         getEnv("MEDIA_S3_REGION", "us-east-1"),
		MediaS3Bucket:         getEnv("MEDIA_S3_BUCKET", ""),
		MediaS3AccessKey:      getEnv("MEDIA_S3_ACCESS_KEY", ""),
		MediaS3SecretKey:      getEnv("MEDIA_S3_SECRET_KEY", ""),
		MediaS3UseSSL:         getEnvBool("MEDIA_S3_USE_SSL", true),
		MediaBackfill:         getEnvBool("MEDIA_BACKFILL", true),
	}
	cfg.HTTPWriteTimeout = time.Duration(
		getEnvInt("HTTP_WRITE_TIMEOUT_SECONDS", int(max(cfg.RequestTimeout, cfg.ReportRequestTimeout)/time.Second)+10),
	) * time.Second
	cfg.validate()
	return cfg
}

// validate fails fast on unsafe production configuration. Catching a missing or
// default secret at boot — rather than silently signing tokens with a public
// default — turns a silent security hole into a loud, obvious deploy failure.
func (c Config) validate() {
	if c.AppRole != "all" && c.AppRole != "api" && c.AppRole != "worker" {
		slog.Error("invalid APP_ROLE (all, api or worker)", "value", c.AppRole)
		os.Exit(1)
	}
	if c.PaymentProvider != "mock" && c.PaymentProvider != "stripe" {
		slog.Error("invalid PAYMENT_PROVIDER", "value", c.PaymentProvider)
		os.Exit(1)
	}
	if c.ParcelTracker != "none" && c.ParcelTracker != "fake" {
		slog.Error("invalid PARCEL_TRACKER", "value", c.ParcelTracker)
		os.Exit(1)
	}
	if c.EmailProvider != "log" && c.EmailProvider != "smtp" {
		slog.Error("invalid EMAIL_PROVIDER", "value", c.EmailProvider)
		os.Exit(1)
	}
	if c.PlatformCommissionBPS < 0 || c.PlatformCommissionBPS > 5000 {
		slog.Error("invalid PLATFORM_COMMISSION_BPS (0-5000)", "value", c.PlatformCommissionBPS)
		os.Exit(1)
	}
	if c.PayoutHoldDays < 0 || c.PayoutHoldDays > 60 {
		slog.Error("invalid PAYOUT_HOLD_DAYS (0-60)", "value", c.PayoutHoldDays)
		os.Exit(1)
	}
	if problems := c.pushProblems(); len(problems) > 0 {
		slog.Error("invalid push configuration", "problems", problems)
		os.Exit(1)
	}
	if c.MediaStorage != "local" && c.MediaStorage != "s3" {
		slog.Error("invalid MEDIA_STORAGE", "value", c.MediaStorage)
		os.Exit(1)
	}
	if problems := c.demoCatalogProblems(); len(problems) > 0 {
		slog.Error("invalid SEED_DEMO_CATALOG configuration", "problems", problems)
		os.Exit(1)
	}
	if c.AppEnv != "prod" {
		if c.JWTSecret == defaultInsecureSecret {
			slog.Warn("using the built-in default JWT secret; set JWT_SECRET before production")
		}
		return
	}
	if problems := c.productionProblems(); len(problems) > 0 {
		slog.Error("invalid production configuration", "problems", problems)
		os.Exit(1)
	}
}

// demoCatalogProblems returns why the demo catalog seed cannot run with this
// config: it signs in as the demo accounts and pays its orders through the
// mock provider. Pure like productionProblems so it is unit-testable.
func (c Config) demoCatalogProblems() []string {
	if !c.SeedDemoCatalog {
		return nil
	}
	var problems []string
	if !c.SeedDemoData {
		problems = append(problems, "SEED_DEMO_CATALOG needs SEED_DEMO_DATA=true")
	}
	if c.PaymentProvider != "mock" {
		problems = append(problems, "SEED_DEMO_CATALOG needs PAYMENT_PROVIDER=mock")
	}
	return problems
}

// productionProblems returns the reasons this config is unsafe to run as a
// production build (empty slice means safe). Kept pure and separate from
// validate() so it is unit-testable without triggering os.Exit.
func (c Config) productionProblems() []string {
	var problems []string
	if c.JWTSecret == "" || c.JWTSecret == defaultInsecureSecret {
		problems = append(problems, "JWT_SECRET must be set to a strong, non-default value")
	} else if len(c.JWTSecret) < 32 {
		problems = append(problems, "JWT_SECRET should be at least 32 characters")
	}
	if c.SeedDemoData {
		problems = append(problems, "SEED_DEMO_DATA must be false in production")
	}
	if c.SeedDemoCatalog {
		problems = append(problems, "SEED_DEMO_CATALOG must be false in production")
	}
	if c.PaymentProvider != "stripe" {
		problems = append(problems, "PAYMENT_PROVIDER must be stripe in production")
	}
	if c.StripeSecretKey == "" || c.StripePublishableKey == "" || c.StripeWebhookSecret == "" {
		problems = append(problems, "Stripe keys and webhook secret must be set in production")
	}
	if c.OTLPTracesEndpoint == "" {
		problems = append(problems, "OTEL_EXPORTER_OTLP_TRACES_ENDPOINT must be set in production")
	}
	// The log provider would write notification text into the logs.
	if c.PushProvider == "log" {
		problems = append(problems, "PUSH_PROVIDER must be none or fcm in production")
	}
	// Points would be spent before the order that earned them can be returned.
	if c.PointsDelay < pointsDelayDays*24*time.Hour {
		problems = append(problems, "POINTS_DELAY_MINUTES must cover the 14 days for returns in production")
	}
	// The fake carrier would mark real orders as delivered.
	if c.ParcelTracker == "fake" {
		problems = append(problems, "PARCEL_TRACKER must not be fake in production")
	}
	// The log provider would write live password-reset codes into the logs.
	if c.EmailProvider != "smtp" {
		problems = append(problems, "EMAIL_PROVIDER must be smtp in production")
	}
	if c.SMTPHost == "" || c.SMTPPort <= 0 {
		problems = append(problems, "SMTP_HOST and SMTP_PORT must be set in production")
	}
	if from, err := mail.ParseAddress(c.EmailFrom); err != nil ||
		strings.HasSuffix(strings.ToLower(from.Address), "@localhost") {
		problems = append(problems, "EMAIL_FROM must be a real sender address in production")
	}
	// Local media lives on one container's disk: replicas would each see a
	// different set of files and a redeploy would lose them.
	if c.MediaStorage != "s3" {
		problems = append(problems, "MEDIA_STORAGE must be s3 in production")
	}
	if c.MediaS3Endpoint == "" || c.MediaS3Bucket == "" ||
		c.MediaS3AccessKey == "" || c.MediaS3SecretKey == "" {
		problems = append(problems, "MEDIA_S3_ENDPOINT, MEDIA_S3_BUCKET and MEDIA_S3 keys must be set in production")
	}
	if !strings.HasPrefix(c.MediaPublicBaseURL, "https://") {
		problems = append(problems, "MEDIA_PUBLIC_BASE_URL must be an HTTPS URL in production")
	}
	if !strings.HasPrefix(c.MarketplaceBaseURL, "https://") ||
		isPlaceholderURL(c.MarketplaceBaseURL) {
		problems = append(problems, "MARKETPLACE_BASE_URL must be the production HTTPS marketplace origin")
	}
	if c.AndroidAppID == "" ||
		strings.HasPrefix(strings.ToLower(c.AndroidAppID), "com.example.") ||
		strings.Contains(strings.ToLower(c.AndroidAppID), "yourcompany") ||
		len(c.AndroidSHA256Fingerprints) == 0 {
		problems = append(problems, "ANDROID_APP_ID and ANDROID_SHA256_CERT_FINGERPRINTS are required")
	} else {
		for _, fingerprint := range c.AndroidSHA256Fingerprints {
			if !androidFingerprintPattern.MatchString(fingerprint) {
				problems = append(problems, "every Android certificate fingerprint must be a colon-separated SHA-256 value")
				break
			}
		}
	}
	if c.AppleAppID == "" ||
		!strings.Contains(c.AppleAppID, ".") ||
		strings.Contains(strings.ToLower(c.AppleAppID), "com.example.") ||
		strings.Contains(strings.ToLower(c.AppleAppID), "yourcompany") ||
		strings.Contains(strings.ToUpper(c.AppleAppID), "YOURTEAMID") {
		problems = append(problems, "APPLE_APP_ID must be TEAM_ID.BUNDLE_ID")
	}
	if len(c.AllowedOrigins) == 0 {
		problems = append(problems, "CORS_ALLOWED_ORIGINS must contain the production web origins")
	}
	for _, origin := range c.AllowedOrigins {
		if !strings.HasPrefix(origin, "https://") ||
			isPlaceholderURL(origin) {
			problems = append(problems, "CORS_ALLOWED_ORIGINS must contain only production HTTPS origins")
			break
		}
	}
	return problems
}

func isPlaceholderURL(raw string) bool {
	parsed, err := url.Parse(raw)
	if err != nil || parsed.Hostname() == "" {
		return true
	}
	host := strings.ToLower(parsed.Hostname())
	return host == "localhost" ||
		host == "127.0.0.1" ||
		strings.HasSuffix(host, ".example") ||
		strings.HasSuffix(host, ".example.com") ||
		strings.Contains(host, "your-domain")
}

func getEnv(key, fallback string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return fallback
}

func getEnvInt(key string, fallback int) int {
	if value := os.Getenv(key); value != "" {
		if parsed, err := strconv.Atoi(value); err == nil {
			return parsed
		}
		slog.Warn("invalid integer env var; using fallback", "key", key, "value", value, "fallback", fallback)
	}
	return fallback
}

// getEnvLogLevel reads debug, info, warn or error in any case.
func getEnvLogLevel(key string, fallback slog.Level) slog.Level {
	if value := os.Getenv(key); value != "" {
		var level slog.Level
		if err := level.UnmarshalText([]byte(strings.TrimSpace(value))); err == nil {
			return level
		}
		slog.Warn("invalid log level env var; using fallback", "key", key, "value", value, "fallback", fallback.String())
	}
	return fallback
}

func getEnvUint(key string, fallback uint64) uint64 {
	if value := os.Getenv(key); value != "" {
		if parsed, err := strconv.ParseUint(value, 10, 64); err == nil {
			return parsed
		}
		slog.Warn("invalid unsigned env var; using fallback", "key", key, "value", value, "fallback", fallback)
	}
	return fallback
}

func getEnvFloat(key string, fallback float64) float64 {
	if value := os.Getenv(key); value != "" {
		if parsed, err := strconv.ParseFloat(value, 64); err == nil && parsed >= 0 && parsed <= 1 {
			return parsed
		}
		slog.Warn("invalid ratio env var; using fallback", "key", key, "value", value, "fallback", fallback)
	}
	return fallback
}

func getEnvBool(key string, fallback bool) bool {
	if value := os.Getenv(key); value != "" {
		if parsed, err := strconv.ParseBool(value); err == nil {
			return parsed
		}
		slog.Warn("invalid boolean env var; using fallback", "key", key, "value", value, "fallback", fallback)
	}
	return fallback
}

func getEnvList(key string, fallback []string) []string {
	value := strings.TrimSpace(os.Getenv(key))
	if value == "" {
		return fallback
	}
	items := strings.Split(value, ",")
	result := make([]string, 0, len(items))
	for _, item := range items {
		if trimmed := strings.TrimSpace(item); trimmed != "" {
			result = append(result, trimmed)
		}
	}
	return result
}

// pushProblems checks the push provider and, for FCM, that its project and
// service-account key file are named (the file is read at startup).
func (c Config) pushProblems() []string {
	switch c.PushProvider {
	case "none", "log":
		return nil
	case "fcm":
		var problems []string
		if c.FCMProjectID == "" {
			problems = append(problems, "FCM_PROJECT_ID is required with PUSH_PROVIDER=fcm")
		}
		if c.FCMCredentialsFile == "" {
			problems = append(problems, "FCM_CREDENTIALS_FILE is required with PUSH_PROVIDER=fcm")
		}
		return problems
	default:
		return []string{"PUSH_PROVIDER must be none, log or fcm"}
	}
}

// mongoCompressors drops "none", which turns wire compression off.
func mongoCompressors(names []string) []string {
	kept := []string{}
	for _, name := range names {
		if !strings.EqualFold(name, "none") {
			kept = append(kept, strings.ToLower(name))
		}
	}
	return kept
}
