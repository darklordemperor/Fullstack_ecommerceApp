# Full-Stack E-Commerce Marketplace

A multi-seller marketplace with a Go/MongoDB API, a Flutter shopping and seller
application, and an Angular operations dashboard. It connects product discovery,
seller storefronts, cart checkout, inventory reservations, payments, order
fulfillment, promotions, customer support, and platform administration.

Current implementation and local verification snapshot: **2026-12-07** (including
device push notifications and per-category push preferences on top of `b2f9804`).
The application has passed local backend (unit, MongoDB, S3-mock, Redis,
`golangci-lint`), browser (70 Angular unit tests, Playwright), and Flutter/Android
checks (364 Flutter tests, clean `dart analyze`, deterministic journey, plus
2026-12-07 native Android API 36 English auth and Thai shopping at 200% font
scale); production deployment, real SMTP/FCM providers, and external Stripe
test-mode execution remain unverified.

Start with [Project purpose, structure, and current status](docs/project-overview.md)
for the complete ownership map, workflows, verification evidence, and release gaps.

For implementation detail, see the [feature and source map](docs/feature-map.md):
feature ownership, client capability differences, Flutter routes, API groups,
MongoDB collections/migrations, recovery workers, and verification boundaries.

## Applications and users

| Component | Purpose | Main users |
| --- | --- | --- |
| [backend/](backend/) | Versioned API, business rules, MongoDB persistence, payment adapters, recovery workers | All clients |
| [frontend/](frontend/) | EN/TH shopping app, seller tools, and Flutter admin screens | Customers, approved sellers, admins |
| [web_dashboard/](web_dashboard/) | Browser control plane and seller inventory ledger | Admins/admin managers, approved sellers |

Customers browse public products, flash sales, product Q&A, and storefronts,
subscribe to back-in-stock alerts, manage address books, wishlists, and carts,
apply promotions, pay (or retry/cancel unpaid orders), download PDF receipts,
track order timelines, request refunds, contact support, and manage privacy
consents, data exports, or account deletion. Sellers manage products, shipping
rates, storefront details, coupons, flash sales, customer questions, restock
demand, fulfillment, analytics, and inventory movements. Admins moderate
users/products/questions/flash sales, approve sellers, handle operational
queues, manage promotions/support/refunds, and investigate audit logs across
both the 7-tab Flutter admin UI and the Angular control plane. Only an admin
manager can create another admin account.

## Repository structure

~~~text
backend/
  cmd/api/                         Process entrypoint
  internal/app/                    Dependency wiring, router, workers, shutdown
  internal/domain/                 Storage-neutral models, errors, ports
  internal/application/usecase/    Business workflows
  internal/adapter/                HTTP, MongoDB, payment, email, media, receipt, push, Redis rate-limit adapters
  internal/platform/               Configuration, metrics, logging, tracing
  internal/architecture/           Dependency-boundary tests
  api/openapi.yaml                 HTTP contract
frontend/
  lib/core/                        Shared infrastructure and app shell support
  lib/features/<feature>/
    data/                          Repository implementations
    domain/                        Entities, contracts, reusable use cases
    presentation/                  Generated providers, screens, widgets
  lib/l10n/                        EN/TH resources and generated localizations
  test/                            Unit, provider, widget, architecture tests
  integration_test/                Native-device customer journeys
  test_driver/                     Host driver and screenshot/result export
web_dashboard/
  src/app/core/                    Auth storage, configuration, HTTP boundary
  src/app/shared/domain/           Shared types
  src/app/features/{auth,admin,seller}/
    domain/                        Feature models and pure helpers
    data-access/                   API services
    application/                   Signal stores
    presentation/                  Standalone components and templates
  e2e/                             Playwright browser journeys
monitoring/                        Prometheus rules and Grafana provisioning
testdata/                          Disposable cross-client backend fixture
.github/workflows/                 Backend, Flutter, and Angular CI
docs/                              Product, architecture, deployment, runbooks
~~~

Detailed architecture: [backend](backend/docs/architecture.md),
[Flutter](frontend/docs/flutter_architecture.md),
[Angular](web_dashboard/docs/architecture.md).
Contributor guidance: [AGENTS.md](AGENTS.md) (Claude Code loads it through [CLAUDE.md](CLAUDE.md)).

## Run locally

The checked-in manifests select Go **1.26.10** with toolchain **go1.26.12**.
This machine validated Flutter **3.50.2** / Dart **3.14.2** (CI pins the same).
Angular dependencies declare **^22.3.3**; CI uses Node **24**.
Use the lockfiles for resolved dependency versions.

For the Docker backend, create the local environment file only if it is absent:

~~~powershell
if (-not (Test-Path backend/.env)) {
    Copy-Item backend/.env.example backend/.env
}
~~~

Edit the ignored file before starting services. Set a strong local JWT secret.
For Docker Compose, set its Mongo URI to
`mongodb://mongo:27017/?replicaSet=rs0&directConnection=true`.
The example's `localhost:27018` address is for a backend process running directly
on the host, rather than inside the Compose network.

~~~powershell
docker compose up -d --build
~~~

Backend API: `http://localhost:8080/api/v1`. MongoDB host port: `27018`.
Operational endpoints: `/healthz`, `/readyz`, `/metrics`.
Public share pages and association files are served outside `/api/v1`.
The API contract is [backend/api/openapi.yaml](backend/api/openapi.yaml).

From `frontend/`:

~~~powershell
flutter pub get
flutter run --dart-define-from-file=env/dev.json
~~~

For Flutter web, use `flutter run -d chrome --web-port 8082`.
Android emulator requests use `http://10.0.2.2:8080/api/v1`;
host browsers use `http://localhost:8080/api/v1`.
An explicit `API_BASE_URL` disables the development host failover.
Staging/production require configured URLs, and production rejects insecure
HTTP and placeholder API URLs.

From `web_dashboard/`:

~~~powershell
npm ci
npm start
~~~

The dashboard opens at `http://localhost:4200`.
Demo accounts are seeded only with `SEED_DEMO_DATA=true`; see the seed routine
in `backend/internal/app/app.go`. Disable demo seeding in production.

`SEED_DEMO_CATALOG=true` (with `SEED_DEMO_DATA=true` and the mock payment
provider) also fills an empty database with a demo store through the normal
use cases: ten products with generated photos (one with size variants, one
sold out), shop and platform coupons, two addresses, orders that are delivered,
shipped, paid and awaiting payment, reviews, a support ticket, a refund request
and a cart. It runs once: restarts skip it while the demo seller has products.
Use a fresh `MONGO_DB` to try it on a machine that already has data; see
`backend/internal/app/demo_catalog.go`.

### One-click debugging in VS Code

`docker-compose.debug-mock.yml` layers a seeded development setup over
`docker-compose.yml` (mock payments, `log` email and push, demo users and
catalog) without editing `backend/.env`:

~~~powershell
docker compose -f docker-compose.yml -f docker-compose.debug-mock.yml up -d --build --wait
~~~

The launch configurations in `.vscode/launch.json` run that through
`scripts/vscode-debug-prepare.mjs` before starting the Flutter app: it creates
`backend/.env` from the example only when absent, creates the `.git/java-sockets`
directory the Windows Gradle workaround needs, starts the stack (`--reset-db`
removes its volumes first) and, with `--cold-boot`, restarts the first Android
emulator without its snapshot and waits for it to boot.

### UI screenshot catalogue

One command rebuilds screenshots of every Flutter page (guest, customer,
Thai, seller, admin) and the Angular dashboard, plus a PDF of them:

~~~powershell
cd web_dashboard
npm run screens
~~~

It needs Docker, Flutter and the dashboard's Playwright browsers
(`npx playwright install chromium`). It starts the disposable seeded stack in
`testdata/docker-compose.screens.yml` (API on port 18081), builds the Flutter
web app into `frontend/build/web-screens` and serves it on 18082, reuses or
starts the dashboard on 14200, then removes the stack. Output goes to
`web_dashboard/test-results/screens` (or `SCREENS_OUT_DIR`): one PNG per
screen, `manifest.json` and `catalogue.pdf`. `-- --keep` leaves the stack up;
`-- --skip-flutter-build` reuses the last web build. The exit code is non-zero
when a screen fails. The screen list is `web_dashboard/tools/screens-catalogue.mjs`;
`npm run test:tools` fails when a Flutter route has no screenshot there.

## Payments and recovery

Checkout transactionally reserves stock and creates pending seller-grouped
orders. Stripe PaymentSheet presents the payment UI; verified provider events
determine payment success. Development also has an explicit authenticated mock
confirmation flow, which is rejected in production.

Reservation expiry restores unpaid stock. Durable webhook receipts protect
against duplicate payment/refund application. Refund approval submits an
idempotent provider refund; webhooks and a leased reconciliation worker resolve
the final state. Shipping currently uses seller-entered carrier and tracking
details, rather than carrier event integration.

See [the workflow guide](docs/project-overview.md#checkout-payments-and-recovery)
and [the production operations guide](docs/admin-production-operations.md).

## Verification

From `backend/`:

~~~powershell
go test ./...
go vet ./...
go build ./...
./scripts/test-integration.ps1
~~~

`./scripts/load-test.ps1` (Docker only; `-Duration 5m`, `-ApiInstances 3`, `-KeepStack`) runs the
k6 script `backend/loadtest/checkout.js` against its own disposable stack
(`testdata/docker-compose.load.yml`, API port 18090, mock payments, rate limits
lifted): catalog browsing at a fixed request rate, cart → checkout → mock
payment confirmation, and 40 customers racing for 25 units of one product. It
fails when p95 latency or error-rate thresholds are missed, or when the raced
product's remaining stock plus units sold differs from what it started with.
The k6 summary is written to `backend/loadtest/results/` (ignored by Git).
On **2026-12-10** a one-minute run on the development PC (Docker Desktop, one
API container) served 307 requests/s with 0% errors: browse p95 4 ms,
checkout p95 68 ms, 3,749 paid orders, buy-now p95 591 ms during the race,
and exactly 25 of 40 racers bought (stock 0, none oversold). These are
single-machine numbers, not a capacity plan.

From `frontend/`:

~~~powershell
dart analyze
flutter test --exclude-tags integration
flutter test --tags integration --exclude-tags real-backend
~~~

The latest local Flutter run (**2026-12-07**) passed **364 tests** plus the
deterministic journey with clean package-root `dart analyze`.
On **2026-12-07** the Android API 36 emulator passed English auth and the full
real-backend Thai shopping journey at native 200% font scale with keyboard-open
forms: registration with privacy consent, email verification and password reset
via Mailpit SMTP, profile photo upload, address-book checkout, shop shipping
fee, stock rejection/retry, mock payment, unpaid-order pay-again and cancel,
Load more pagination, flash-sale pricing, back-in-stock notification, product
Q&A, PDF receipt download, open-order deletion refusal plus clean-account
deletion, and logout. This verifies the development mock payment provider and
local Mailpit SMTP capture.

See [Android shopping verification](docs/android-shopping-verification.md) for
the `flutter drive` command, disposable-fixture guard, screenshot export,
Windows Java workaround, and settings/data cleanup. The Android CI definition
runs English authentication followed by Thai shopping at native 200% font scale
on API 35 (with `E2E_NO_IMPELLER=true` on GPU-less runners) and uploads
logs/screenshots as `android-shopping-evidence`; remote GitHub Actions runs
have passed across backend, Flutter, and Angular workflows (see `AGENTS.md` and
the verification record for exact commit checkpoints).

From `web_dashboard/`:

~~~powershell
npm run check:architecture
npm run check:types
npm run test:coverage
npm run build
npm run e2e:ci
~~~

Real-backend browser and Android commands, fixture cleanup, and the Windows Java
socket workaround are in [the project guide](docs/project-overview.md#verification-and-current-results).
The browser smoke suite uses intercepted responses; the opt-in real-backend
journeys make actual HTTP requests to the disposable backend.

## Operational documentation

- [Backend integration contracts](backend/docs/integration-testing.md)
- [Android shopping results and repeatable commands](docs/android-shopping-verification.md)
- [Admin roles and operational queues](docs/admin-production-operations.md)
- [Promotions, storefronts, and follower notifications](docs/p3-marketplace-growth.md)
- [Product/seller deep-link deployment](docs/p3-deep-link-deployment.md)
- [Logs, metrics, tracing, and monitoring](docs/observability-runbook.md)
- [Firebase activation and release symbols](docs/firebase-observability-setup.md)
- [Seven-commit organization and original file inventory](docs/local-change-commit-plan.md)

Signing keys, environment values, payment credentials, production domains,
association-file identities, and telemetry configuration must be supplied by
the deployment environment. Local test success is not a production release sign-off.
