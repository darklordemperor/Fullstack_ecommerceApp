// Package app is the backend composition root. It wires concrete adapters to
// application use cases and owns process lifecycle; business rules remain in
// the application and domain layers.
package app

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"sync"
	"syscall"
	"time"

	"ecommerce/backend/internal/adapter/mongodb/db"
	"ecommerce/backend/internal/adapter/mongodb/repository"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
	"ecommerce/backend/internal/platform/observability"
	"golang.org/x/crypto/bcrypt"
)

// migrationTimeout covers building an index on a large order history, and an
// instance waiting for the one that builds it. Giving up sooner would make
// every restart fail the same way.
const migrationTimeout = 10 * time.Minute

// Run starts the API process and blocks until it receives a shutdown signal.
func Run() {
	observability.Setup(slog.LevelInfo)

	cfg := config.Load()
	// Configuration problems are always logged; LOG_LEVEL applies from here.
	observability.Setup(cfg.LogLevel)

	shutdownTracing, err := observability.SetupTracing(
		context.Background(),
		cfg.ServiceName,
		cfg.ServiceVersion,
		cfg.AppEnv,
		cfg.OTLPTracesEndpoint,
		cfg.TraceSampleRatio,
	)
	if err != nil {
		slog.Error("failed to initialize tracing", "error", err)
		os.Exit(1)
	}
	defer func() {
		shutdownCtx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer cancel()
		if err := shutdownTracing(shutdownCtx); err != nil {
			slog.Error("failed to flush traces", "error", err)
		}
	}()

	mongoDB, err := db.Connect(
		cfg.MongoURI, cfg.MongoDB, cfg.MongoMaxPool, cfg.MongoMinPool,
		db.WithCommandMonitor(cfg.MongoSlowCommand),
		db.WithClientTuning(db.ClientTuning{
			Compressors: cfg.MongoCompressors, MaxConnIdle: cfg.MongoMaxConnIdle,
			MaxConnecting: cfg.MongoMaxConnecting, OperationTimeout: cfg.MongoOperationTimeout,
		}),
	)
	if err != nil {
		slog.Error("failed to connect to MongoDB", "error", err)
		os.Exit(1)
	}

	{
		migCtx, migCancel := context.WithTimeout(context.Background(), migrationTimeout)
		err := db.RunMigrations(migCtx, mongoDB.Database)
		migCancel()
		if err != nil {
			slog.Error("failed to run database migrations", "error", err)
			os.Exit(1)
		}
	}

	application, err := New(cfg, mongoDB)
	if err != nil {
		slog.Error("failed to build application", "error", err)
		os.Exit(1)
	}
	handler, workers := forRole(cfg.AppRole, application)
	slog.Info("process role", "role", cfg.AppRole, "workers", len(workers))
	runServer(handler, mongoDB, cfg, application.Close, workers...)
}

// runServer starts the HTTP server and shuts it down gracefully on SIGINT /
// SIGTERM: it stops accepting new connections, lets in-flight requests finish
// (up to a deadline), then disconnects from MongoDB. Without this, a rolling
// deploy behind a load balancer would sever active requests mid-flight.
func runServer(
	router http.Handler,
	mongoDB *db.Mongo,
	cfg config.Config,
	closeApp func(),
	workers ...func(context.Context),
) {
	// Every phase of a connection is bounded, so slow or idle clients cannot
	// hold server resources: headers in 10 s, the whole request in
	// HTTPReadTimeout, the response in HTTPWriteTimeout (the chat event
	// stream lifts it for its own connection), idle keep-alives closed after
	// HTTPIdleTimeout.
	srv := &http.Server{
		Addr:              ":" + cfg.Port,
		Handler:           router,
		ReadHeaderTimeout: 10 * time.Second,
		ReadTimeout:       cfg.HTTPReadTimeout,
		WriteTimeout:      cfg.HTTPWriteTimeout,
		IdleTimeout:       cfg.HTTPIdleTimeout,
		MaxHeaderBytes:    cfg.MaxHeaderBytes,
	}

	go func() {
		slog.Info("server started", "port", cfg.Port, "env", cfg.AppEnv)
		if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			slog.Error("server failed", "error", err)
			os.Exit(1)
		}
	}()
	workerCtx, stopWorkers := context.WithCancel(context.Background())
	var workerGroup sync.WaitGroup
	for _, worker := range workers {
		workerGroup.Add(1)
		go func(run func(context.Context)) {
			defer workerGroup.Done()
			run(workerCtx)
		}(worker)
	}

	quit := make(chan os.Signal, 1)
	signal.Notify(quit, os.Interrupt, syscall.SIGTERM)
	<-quit
	slog.Info("shutdown signal received; draining connections")
	stopWorkers()

	ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
	defer cancel()
	if err := srv.Shutdown(ctx); err != nil {
		slog.Error("graceful shutdown failed", "error", err)
	}
	closeApp()
	if err := mongoDB.Client.Disconnect(ctx); err != nil {
		slog.Error("mongo disconnect failed", "error", err)
	}
	workerGroup.Wait()
	slog.Info("server stopped cleanly")
}

func seedDefaultTestUser(userRepo *repository.UserRepository) error {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	users := []*model.User{
		{
			Name:         "Test",
			Lastname:     "Customer",
			Age:          25,
			Gender:       "Other",
			Email:        "test@example.com",
			Address:      "Bangkok, Thailand",
			Role:         []string{"customer"},
			SellerStatus: "none",
		},
		{
			Name:           "Test",
			Lastname:       "Seller",
			Age:            30,
			Gender:         "Other",
			Email:          "seller@example.com",
			Address:        "Bangkok, Thailand",
			Role:           []string{"customer", "seller"},
			ShopName:       "Demo Seller Shop",
			ShopLocation:   "Bangkok",
			TaxPayerNumber: "TAX-DEMO-001",
			SellerStatus:   "approved",
		},
		{
			Name:         "Admin",
			Lastname:     "User",
			Age:          30,
			Gender:       "Other",
			Email:        "admin@example.com",
			Address:      "Bangkok, Thailand",
			Role:         []string{"admin", "admin_manager"},
			SellerStatus: "none",
		},
	}

	for _, user := range users {
		if err := seedUser(ctx, userRepo, user); err != nil {
			return err
		}
	}
	return nil
}

func seedUser(ctx context.Context, userRepo *repository.UserRepository, user *model.User) error {
	existing, err := userRepo.FindByEmail(ctx, user.Email)
	if err != nil {
		return err
	}
	if existing != nil {
		// Demo accounts seeded before consents were recorded get the same
		// consents a new demo account gets. Any recorded choice is kept.
		if _, recorded := model.FindConsent(existing.Consents, model.ConsentPrivacyPolicy); !recorded {
			for _, consent := range model.RegistrationConsents(false, time.Now().UTC()) {
				if err := userRepo.SetConsent(ctx, existing.ID, consent); err != nil {
					return err
				}
			}
			slog.InfoContext(ctx, "recorded demo user consents", "email", user.Email)
		}
		slog.InfoContext(ctx, "default test user ready", "email", user.Email)
		return nil
	}

	hash, err := bcrypt.GenerateFromPassword([]byte("abc12345"), bcrypt.DefaultCost)
	if err != nil {
		return err
	}
	user.Password = string(hash)
	// Demo accounts stand in for registered users, so they accept the current
	// policy as registration would (marketing off).
	user.Consents = model.RegistrationConsents(false, time.Now().UTC())
	if err := userRepo.Create(ctx, user); err != nil {
		if errors.Is(err, domain.ErrEmailAlreadyExists) {
			// Another instance starting at the same time seeded it first.
			return nil
		}
		return err
	}
	slog.InfoContext(ctx, "seeded default test user", "email", user.Email)
	return nil
}

// forRole returns what a process of this APP_ROLE serves and runs. An "api"
// process serves the whole API with only its process-local workers; a
// "worker" process runs every worker and answers only the operational
// endpoints (health, readiness, metrics), so it can sit outside the load
// balancer; "all" does both, as a single instance always has.
func forRole(role string, application *Application) (http.Handler, []func(context.Context)) {
	all := append(append([]func(context.Context){}, application.Workers...), application.BackgroundWorkers...)
	switch role {
	case "api":
		return application.Handler, application.Workers
	case "worker":
		return operationalOnly(application.Handler), all
	default:
		return application.Handler, all
	}
}

// operationalOnly passes health, readiness and metrics through and answers
// 404 for everything else.
func operationalOnly(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/healthz", "/readyz", "/metrics":
			next.ServeHTTP(w, r)
		default:
			http.NotFound(w, r)
		}
	})
}
