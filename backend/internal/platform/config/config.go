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
	AppEnv                    string
	MongoURI                  string
	MongoDB                   string
	JWTSecret                 string
	Port                      string
	MongoMaxPool              uint64
	MongoMinPool              uint64
	RequestTimeout            time.Duration
	RateLimitRPS              int
	RateLimitBurst            int
	AccessTokenTTL            time.Duration
	RefreshTokenTTL           time.Duration
	CheckoutReservationTTL    time.Duration
	ReservationRetention      time.Duration
	ReservationSweepInterval  time.Duration
	PaymentEventRetention     time.Duration
	RefundReconcileInterval   time.Duration
	RefundReconcileLease      time.Duration
	SeedDemoData              bool
	AllowedOrigins            []string
	PaymentProvider           string
	StripeSecretKey           string
	StripePublishableKey      string
	StripeWebhookSecret       string
	ServiceName               string
	ServiceVersion            string
	OTLPTracesEndpoint        string
	TraceSampleRatio          float64
	MarketplaceBaseURL        string
	AndroidAppID              string
	AndroidSHA256Fingerprints []string
	AppleAppID                string
	// EmailProvider is "log" (development: codes go to the API log) or "smtp".
	EmailProvider string
	SMTPHost      string
	SMTPPort      int
	SMTPUsername  string
	SMTPPassword  string
	EmailFrom     string
}

// defaultInsecureSecret is the built-in dev secret. Signing production tokens
// with it would let anyone forge a valid JWT, so validate() refuses to boot a
// prod build that still uses it.
const defaultInsecureSecret = "supersecretkey"

var androidFingerprintPattern = regexp.MustCompile(
	`^(?:[0-9A-Fa-f]{2}:){31}[0-9A-Fa-f]{2}$`,
)

func Load() Config {
	cfg := Config{
		AppEnv:         getEnv("APP_ENV", "dev"),
		MongoURI:       getEnv("MONGO_URI", "mongodb://localhost:27017"),
		MongoDB:        getEnv("MONGO_DB", "ecommerce"),
		JWTSecret:      getEnv("JWT_SECRET", defaultInsecureSecret),
		Port:           getEnv("PORT", "8080"),
		MongoMaxPool:   getEnvUint("MONGO_MAX_POOL_SIZE", 100),
		MongoMinPool:   getEnvUint("MONGO_MIN_POOL_SIZE", 5),
		RequestTimeout: time.Duration(getEnvInt("REQUEST_TIMEOUT_SECONDS", 15)) * time.Second,
		RateLimitRPS:   getEnvInt("RATE_LIMIT_RPS", 20),
		RateLimitBurst: getEnvInt("RATE_LIMIT_BURST", 40),
		// Short-lived access token: the client silently refreshes it on 401
		// using the long-lived refresh token, so a leaked access token is only
		// useful for ~15 minutes.
		AccessTokenTTL:           time.Duration(getEnvInt("ACCESS_TOKEN_TTL_MINUTES", 15)) * time.Minute,
		RefreshTokenTTL:          time.Duration(getEnvInt("REFRESH_TOKEN_TTL_HOURS", 720)) * time.Hour,
		CheckoutReservationTTL:   time.Duration(getEnvInt("CHECKOUT_RESERVATION_TTL_MINUTES", 15)) * time.Minute,
		ReservationRetention:     time.Duration(getEnvInt("STOCK_RESERVATION_RETENTION_HOURS", 720)) * time.Hour,
		ReservationSweepInterval: time.Duration(getEnvInt("STOCK_RESERVATION_SWEEP_SECONDS", 15)) * time.Second,
		PaymentEventRetention:    time.Duration(getEnvInt("PAYMENT_EVENT_RETENTION_HOURS", 2160)) * time.Hour,
		RefundReconcileInterval:  time.Duration(getEnvInt("REFUND_RECONCILE_INTERVAL_SECONDS", 15)) * time.Second,
		RefundReconcileLease:     time.Duration(getEnvInt("REFUND_RECONCILE_LEASE_SECONDS", 60)) * time.Second,
		SeedDemoData:             getEnvBool("SEED_DEMO_DATA", false),
		PaymentProvider:          getEnv("PAYMENT_PROVIDER", "mock"),
		StripeSecretKey:          getEnv("STRIPE_SECRET_KEY", ""),
		StripePublishableKey:     getEnv("STRIPE_PUBLISHABLE_KEY", ""),
		StripeWebhookSecret:      getEnv("STRIPE_WEBHOOK_SECRET", ""),
		ServiceName:              getEnv("OTEL_SERVICE_NAME", "ecommerce-backend"),
		ServiceVersion:           getEnv("APP_VERSION", "dev"),
		OTLPTracesEndpoint:       getEnv("OTEL_EXPORTER_OTLP_TRACES_ENDPOINT", ""),
		TraceSampleRatio:         getEnvFloat("OTEL_TRACES_SAMPLER_ARG", 0.1),
		MarketplaceBaseURL:       getEnv("MARKETPLACE_BASE_URL", "http://localhost:8080"),
		AndroidAppID:             getEnv("ANDROID_APP_ID", ""),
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
		EmailProvider: getEnv("EMAIL_PROVIDER", "log"),
		SMTPHost:      getEnv("SMTP_HOST", ""),
		SMTPPort:      getEnvInt("SMTP_PORT", 587),
		SMTPUsername:  getEnv("SMTP_USERNAME", ""),
		SMTPPassword:  getEnv("SMTP_PASSWORD", ""),
		EmailFrom:     getEnv("EMAIL_FROM", "Marketplace <no-reply@localhost>"),
	}
	cfg.validate()
	return cfg
}

// validate fails fast on unsafe production configuration. Catching a missing or
// default secret at boot — rather than silently signing tokens with a public
// default — turns a silent security hole into a loud, obvious deploy failure.
func (c Config) validate() {
	if c.PaymentProvider != "mock" && c.PaymentProvider != "stripe" {
		slog.Error("invalid PAYMENT_PROVIDER", "value", c.PaymentProvider)
		os.Exit(1)
	}
	if c.EmailProvider != "log" && c.EmailProvider != "smtp" {
		slog.Error("invalid EMAIL_PROVIDER", "value", c.EmailProvider)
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
	if c.PaymentProvider != "stripe" {
		problems = append(problems, "PAYMENT_PROVIDER must be stripe in production")
	}
	if c.StripeSecretKey == "" || c.StripePublishableKey == "" || c.StripeWebhookSecret == "" {
		problems = append(problems, "Stripe keys and webhook secret must be set in production")
	}
	if c.OTLPTracesEndpoint == "" {
		problems = append(problems, "OTEL_EXPORTER_OTLP_TRACES_ENDPOINT must be set in production")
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
