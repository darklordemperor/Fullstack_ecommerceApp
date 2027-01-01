package config

import (
	"log/slog"
	"slices"
	"strings"
	"testing"
	"time"
)

func TestProductionProblemsRejectsDefaultSecret(t *testing.T) {
	cfg := Config{AppEnv: "prod", JWTSecret: defaultInsecureSecret}
	if problems := cfg.productionProblems(); len(problems) == 0 {
		t.Fatal("expected the built-in default secret to be rejected in prod")
	}
}

func TestProductionProblemsRejectsShortSecret(t *testing.T) {
	cfg := Config{AppEnv: "prod", JWTSecret: "too-short"}
	if problems := cfg.productionProblems(); len(problems) == 0 {
		t.Fatal("expected a short secret to be rejected in prod")
	}
}

func TestProductionProblemsAcceptsStrongSecret(t *testing.T) {
	cfg := Config{
		AppEnv:                    "prod",
		JWTSecret:                 "a-32-char-or-longer-production-secret-value",
		AllowedOrigins:            []string{"https://admin.acme.co.th"},
		PaymentProvider:           "stripe",
		StripeSecretKey:           "sk_live_test",
		StripePublishableKey:      "pk_live_test",
		StripeWebhookSecret:       "whsec_test",
		OTLPTracesEndpoint:        "https://telemetry.acme.co.th/v1/traces",
		MarketplaceBaseURL:        "https://shop.acme.co.th",
		AndroidAppID:              "com.acme.shop",
		AndroidSHA256Fingerprints: []string{strings.TrimSuffix(strings.Repeat("AA:", 32), ":")},
		AppleAppID:                "A1B2C3D4E5.com.acme.shop",
		EmailProvider:             "smtp",
		SMTPHost:                  "smtp.acme.co.th",
		SMTPPort:                  587,
		EmailFrom:                 "Acme Shop <no-reply@acme.co.th>",
		MediaStorage:              "s3",
		MediaS3Endpoint:           "s3.ap-southeast-1.amazonaws.com",
		MediaS3Bucket:             "acme-shop-media",
		MediaS3AccessKey:          "access",
		MediaS3SecretKey:          "secret",
		MediaPublicBaseURL:        "https://media.acme.co.th",
		PointsDelay:               14 * 24 * time.Hour,
	}
	if problems := cfg.productionProblems(); len(problems) != 0 {
		t.Fatalf("expected a strong secret to pass, got %v", problems)
	}
	cfg.PointsDelay -= time.Minute
	if problems := cfg.productionProblems(); len(problems) != 1 {
		t.Fatalf("points before the days for returns are over: %v", problems)
	}
}

func TestProductionProblemsRejectsPlaceholderMarketplaceIdentity(t *testing.T) {
	cfg := Config{
		AppEnv:                    "prod",
		JWTSecret:                 "a-32-char-or-longer-production-secret-value",
		AllowedOrigins:            []string{"https://admin.your-domain.example"},
		PaymentProvider:           "stripe",
		StripeSecretKey:           "sk_live_replace_me",
		StripePublishableKey:      "pk_live_replace_me",
		StripeWebhookSecret:       "whsec_replace_me",
		OTLPTracesEndpoint:        "https://telemetry.invalid/v1/traces",
		MarketplaceBaseURL:        "https://shop.your-domain.example",
		AndroidAppID:              "com.example.shop",
		AndroidSHA256Fingerprints: []string{"AA:BB"},
		AppleAppID:                "YOURTEAMID.com.example.shop",
	}
	if problems := cfg.productionProblems(); len(problems) < 4 {
		t.Fatalf("expected placeholder link identities to fail closed, got %v",
			problems)
	}
}

func TestLoadRejectsInvalidTraceSampleRatio(t *testing.T) {
	t.Setenv("APP_ENV", "dev")
	t.Setenv("OTEL_TRACES_SAMPLER_ARG", "2")
	cfg := Load()
	if cfg.TraceSampleRatio != 0.1 {
		t.Fatalf("expected safe trace sample fallback, got %v", cfg.TraceSampleRatio)
	}
}

func TestLoadReadsLogLevel(t *testing.T) {
	tests := []struct {
		value string
		want  slog.Level
	}{
		{value: "", want: slog.LevelInfo},
		{value: "debug", want: slog.LevelDebug},
		{value: "WARN", want: slog.LevelWarn},
		{value: " error ", want: slog.LevelError},
		{value: "verbose", want: slog.LevelInfo},
	}
	for _, tt := range tests {
		t.Run(tt.value, func(t *testing.T) {
			t.Setenv("APP_ENV", "dev")
			t.Setenv("LOG_LEVEL", tt.value)
			if got := Load().LogLevel; got != tt.want {
				t.Fatalf("LOG_LEVEL=%q gave %v, want %v", tt.value, got, tt.want)
			}
		})
	}
}

func TestProductionProblemsRejectsMockPayments(t *testing.T) {
	cfg := Config{
		AppEnv: "prod", JWTSecret: "a-32-char-or-longer-production-secret-value",
		AllowedOrigins: []string{"https://shop.example"}, PaymentProvider: "mock",
	}
	if problems := cfg.productionProblems(); len(problems) == 0 {
		t.Fatal("expected mock payments and missing Stripe secrets to be rejected in prod")
	}
}

func TestProductionProblemsRejectsDemoDataAndLocalCors(t *testing.T) {
	cfg := Config{
		AppEnv:         "prod",
		JWTSecret:      "a-32-char-or-longer-production-secret-value",
		SeedDemoData:   true,
		AllowedOrigins: []string{"http://localhost:4200"},
	}
	if problems := cfg.productionProblems(); len(problems) < 2 {
		t.Fatalf("expected demo seed and local CORS failures, got %v", problems)
	}
}

func TestProductionProblemsRejectsDemoCatalog(t *testing.T) {
	cfg := Config{
		AppEnv:          "prod",
		JWTSecret:       "a-32-char-or-longer-production-secret-value",
		SeedDemoCatalog: true,
	}
	if !slices.Contains(cfg.productionProblems(), "SEED_DEMO_CATALOG must be false in production") {
		t.Fatalf("expected the demo catalog to be rejected in prod, got %v", cfg.productionProblems())
	}
}

func TestDemoCatalogProblems(t *testing.T) {
	tests := []struct {
		name string
		cfg  Config
		want int
	}{
		{name: "off", cfg: Config{PaymentProvider: "stripe"}, want: 0},
		{name: "with demo users and mock payments", cfg: Config{
			SeedDemoCatalog: true, SeedDemoData: true, PaymentProvider: "mock",
		}, want: 0},
		{name: "without demo users", cfg: Config{
			SeedDemoCatalog: true, PaymentProvider: "mock",
		}, want: 1},
		{name: "with stripe payments", cfg: Config{
			SeedDemoCatalog: true, SeedDemoData: true, PaymentProvider: "stripe",
		}, want: 1},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := tt.cfg.demoCatalogProblems(); len(got) != tt.want {
				t.Fatalf("demoCatalogProblems() = %v, want %d problems", got, tt.want)
			}
		})
	}
}

func TestLoadUsesDefaultsInDevWithoutExiting(t *testing.T) {
	t.Setenv("APP_ENV", "dev")
	t.Setenv("JWT_SECRET", "")
	cfg := Load()
	if cfg.AppEnv != "dev" {
		t.Fatalf("expected dev env, got %q", cfg.AppEnv)
	}
	if cfg.MongoMaxPool == 0 || cfg.RequestTimeout == 0 {
		t.Fatalf("expected pool/timeout defaults to be populated, got %+v", cfg)
	}
	if cfg.SeedDemoCatalog {
		t.Fatal("the demo catalog must be opt-in")
	}
	if cfg.RestockAlertSweepInterval != 30*time.Second {
		t.Fatalf("restock alert sweep = %s, want 30s", cfg.RestockAlertSweepInterval)
	}
	if cfg.CheckoutReservationTTL != 15*time.Minute ||
		cfg.ReservationRetention != 30*24*time.Hour ||
		cfg.ReservationSweepInterval != 15*time.Second ||
		cfg.PaymentEventRetention != 90*24*time.Hour {
		t.Fatalf("unexpected inventory lifecycle defaults: %+v", cfg)
	}
}

func TestLoadReadsInventoryLifecycleDurations(t *testing.T) {
	t.Setenv("APP_ENV", "dev")
	t.Setenv("CHECKOUT_RESERVATION_TTL_MINUTES", "20")
	t.Setenv("STOCK_RESERVATION_RETENTION_HOURS", "48")
	t.Setenv("STOCK_RESERVATION_SWEEP_SECONDS", "5")
	t.Setenv("PAYMENT_EVENT_RETENTION_HOURS", "168")

	cfg := Load()
	if cfg.CheckoutReservationTTL != 20*time.Minute ||
		cfg.ReservationRetention != 48*time.Hour ||
		cfg.ReservationSweepInterval != 5*time.Second ||
		cfg.PaymentEventRetention != 7*24*time.Hour {
		t.Fatalf("unexpected configured inventory lifecycle: %+v", cfg)
	}
}

func TestProductionProblemsRequireSMTPEmail(t *testing.T) {
	tests := []struct {
		name  string
		cfg   Config
		match string
	}{
		{name: "log provider", cfg: Config{AppEnv: "prod", EmailProvider: "log"}, match: "EMAIL_PROVIDER must be smtp"},
		{name: "missing host", cfg: Config{AppEnv: "prod", EmailProvider: "smtp", SMTPPort: 587}, match: "SMTP_HOST and SMTP_PORT"},
		{
			name:  "localhost sender",
			cfg:   Config{AppEnv: "prod", EmailProvider: "smtp", SMTPHost: "smtp.acme.co.th", SMTPPort: 587, EmailFrom: "Shop <no-reply@localhost>"},
			match: "EMAIL_FROM must be a real sender",
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			problems := strings.Join(tt.cfg.productionProblems(), "; ")
			if !strings.Contains(problems, tt.match) {
				t.Fatalf("expected %q in %q", tt.match, problems)
			}
		})
	}
}

func TestProductionProblemsRequireS3Media(t *testing.T) {
	tests := []struct {
		name  string
		cfg   Config
		match string
	}{
		{name: "local disk", cfg: Config{AppEnv: "prod", MediaStorage: "local"}, match: "MEDIA_STORAGE must be s3"},
		{name: "missing bucket", cfg: Config{AppEnv: "prod", MediaStorage: "s3", MediaS3Endpoint: "s3.example"}, match: "MEDIA_S3_ENDPOINT, MEDIA_S3_BUCKET"},
		{
			name:  "plain http public URL",
			cfg:   Config{AppEnv: "prod", MediaStorage: "s3", MediaPublicBaseURL: "http://media.acme.co.th"},
			match: "MEDIA_PUBLIC_BASE_URL must be an HTTPS URL",
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			problems := strings.Join(tt.cfg.productionProblems(), "; ")
			if !strings.Contains(problems, tt.match) {
				t.Fatalf("expected %q in %q", tt.match, problems)
			}
		})
	}
}

func TestPushConfigValidation(t *testing.T) {
	tests := []struct {
		name string
		cfg  Config
		want int
	}{
		{name: "none", cfg: Config{PushProvider: "none"}, want: 0},
		{name: "log", cfg: Config{PushProvider: "log"}, want: 0},
		{name: "fcm complete", cfg: Config{PushProvider: "fcm", FCMProjectID: "proj", FCMCredentialsFile: "/run/secrets/fcm.json"}, want: 0},
		{name: "fcm missing both", cfg: Config{PushProvider: "fcm"}, want: 2},
		{name: "unknown provider", cfg: Config{PushProvider: "apns"}, want: 1},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := tt.cfg.pushProblems(); len(got) != tt.want {
				t.Fatalf("pushProblems() = %v, want %d problems", got, tt.want)
			}
		})
	}
	prodLog := Config{AppEnv: "prod", PushProvider: "log"}
	if !slices.Contains(prodLog.productionProblems(), "PUSH_PROVIDER must be none or fcm in production") {
		t.Fatalf("expected prod to reject log push provider, got %v", prodLog.productionProblems())
	}
}

func TestProductionRejectsTheFakeCarrier(t *testing.T) {
	const problem = "PARCEL_TRACKER must not be fake in production"
	for tracker, rejected := range map[string]bool{"fake": true, "none": false} {
		cfg := Config{AppEnv: "prod", ParcelTracker: tracker}
		if slices.Contains(cfg.productionProblems(), problem) != rejected {
			t.Errorf("%s: rejected should be %v", tracker, rejected)
		}
	}
}

func TestLoadMongoClientTuningAndReportBudget(t *testing.T) {
	t.Setenv("APP_ENV", "dev")
	cfg := Load()
	if len(cfg.MongoCompressors) != 1 || cfg.MongoCompressors[0] != "snappy" {
		t.Fatalf("compressors default: %v", cfg.MongoCompressors)
	}
	if cfg.MongoMaxConnIdle != 5*time.Minute || cfg.MongoMaxConnecting != 4 || cfg.MongoOperationTimeout != 30*time.Second {
		t.Fatalf("client defaults: idle %s connecting %d timeout %s",
			cfg.MongoMaxConnIdle, cfg.MongoMaxConnecting, cfg.MongoOperationTimeout)
	}
	if cfg.ReportRequestTimeout != 30*time.Second || cfg.HTTPWriteTimeout != 40*time.Second {
		t.Fatalf("report %s write %s: the write timeout must outlast the report budget",
			cfg.ReportRequestTimeout, cfg.HTTPWriteTimeout)
	}
	t.Setenv("MONGO_COMPRESSORS", "none")
	if compressors := Load().MongoCompressors; len(compressors) != 0 {
		t.Fatalf("none must turn compression off: %v", compressors)
	}
}

func TestLoadAppRoleDefaultsToAll(t *testing.T) {
	t.Setenv("APP_ENV", "dev")
	if role := Load().AppRole; role != "all" {
		t.Fatalf("default role %q, want all", role)
	}
	t.Setenv("APP_ROLE", "Worker")
	if role := Load().AppRole; role != "worker" {
		t.Fatalf("role %q, want worker (case-insensitive)", role)
	}
}
