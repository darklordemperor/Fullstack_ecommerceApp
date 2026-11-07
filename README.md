# Full-Stack E-Commerce App

This repository contains a Go/MongoDB backend and a Flutter frontend for a small Shopee-style e-commerce app.

- `backend/`: Go, Gin, MongoDB, JWT auth, bcrypt, customer cart/checkout, seller dashboard, and admin management APIs.
- `frontend/`: Flutter with a feature-first clean architecture — Riverpod (Notifier/AsyncNotifier) state management, constructor-injected Dio networking, GoRouter with centralized auth guards, secure token storage, EN/TH bilingual UI, and a Flutter web admin dashboard.
- `web_dashboard/`: Angular + Tailwind admin dashboard that uses the same backend admin APIs.

## Prerequisites

- Go 1.26 or newer (the module currently selects the patched Go 1.26.10 toolchain)
- Flutter latest stable
- Docker and Docker Compose
- Android Studio/emulator for Android testing

## Run Backend and MongoDB

Create the ignored local environment file once, then start the stack from the
project root:

```bash
cp backend/.env.example backend/.env
docker compose up --build
```

The backend listens on:

```text
http://localhost:8080/api/v1
```

Health and metrics endpoints live at the root (outside the version prefix and the
rate limiter): `GET /healthz`, `GET /readyz`, `GET /metrics`. The full API contract
is documented in [`backend/api/openapi.yaml`](backend/api/openapi.yaml).

Safe backend defaults are documented in `backend/.env.example`; the working
`backend/.env` is intentionally ignored so credentials cannot be committed:

```env
MONGO_URI=mongodb://mongo:27017/?replicaSet=rs0&directConnection=true
MONGO_DB=ecommerce
JWT_SECRET=supersecretkey
PORT=8080
SEED_DEMO_DATA=true
PAYMENT_PROVIDER=mock
```

## Run Flutter

From `frontend/`:

```bash
flutter pub get
flutter run
```

For a specific Android emulator:

```bash
flutter run -d emulator-5554
```

Run the Flutter web admin/client on port `8082`:

```bash
flutter run -d chrome --web-port 8082
```

Run the Angular admin dashboard on port `4200`:

```bash
cd web_dashboard
npm install
npm start
```

API base URL is platform-aware in `frontend/lib/core/constants/api_constants.dart`:

- Android emulator: `http://10.0.2.2:8080/api/v1`
- Web, desktop, iOS simulator: `http://localhost:8080/api/v1`
- Physical device: replace the host with the computer LAN IP if needed.

### Environments (dev / staging / prod)

Each environment has a config file under `frontend/env/`:

| File | APP_ENV | Backend |
| --- | --- | --- |
| `env/dev.json` | `dev` | Platform-aware localhost candidates with dev-only failover |
| `env/staging.json` | `staging` | Fixed staging URL (edit to your real test server) |
| `env/prod.json` | `prod` | Placeholder URL that must be replaced before release |

Select the environment at build time:

```bash
flutter run  --dart-define-from-file=env/dev.json
flutter run  --dart-define-from-file=env/staging.json
flutter build apk --dart-define-from-file=env/prod.json
```

Rules enforced in code (`lib/core/config/env_config.dart`):

- Staging and prod **fail fast at startup** if `API_BASE_URL` is missing —
  a non-dev build can never silently talk to localhost.
- Non-production builds show a corner banner (`DEV` / `STAGING`) so testers
  always know which backend they are hitting.
- Providing `API_BASE_URL` disables the dev-only base URL failover.
- Production rejects HTTP and `.example.com` placeholder API URLs.

## Seeded Test Accounts

The backend seeds these accounts only when `SEED_DEMO_DATA=true`:

| Role | Email | Password | Notes |
| --- | --- | --- | --- |
| Customer | `test@example.com` | `abc12345` | Customer-only buyer account |
| Seller | `seller@example.com` | `abc12345` | Approved seller with shop data |
| Admin manager | `admin@example.com` | `abc12345` | Demo-only admin and admin-account grant authority |

Admin users are routed to `/admin` and are blocked from customer/seller shopping routes.
The production control-plane flows, privilege boundary, migration checks, and
incident workflow are documented in
[`docs/admin-production-operations.md`](docs/admin-production-operations.md).

## Main Flows

Customer:

1. Log in or register with name, lastname, age, gender, address, email, and password.
2. Browse products, add to cart, or use Buy Now.
3. Checkout reserves stock transactionally, creates pending orders, and opens
   Stripe PaymentSheet (or the explicit development mock flow).
4. View payment, fulfilment, and tracking status in My Orders.

Seller:

1. Log in with an approved seller account or apply through Profile.
2. Create products from Seller Dashboard.
3. Advance paid orders through processing, shipped (carrier + tracking required),
   and delivered.
4. Product price is limited to `1-1,000,000` THB.
5. Stock quantity is limited to `0-99`.

Admin:

1. Run Flutter web on port `8082`.
2. Log in with `admin@example.com`.
3. View stats, users, products, and orders.
4. Approve pending seller applications and ban/unban users.
5. Delete products.

## Payments and Release Configuration

Development uses `PAYMENT_PROVIDER=mock`. Mock confirmation is authenticated and
the backend refuses to start in production with mock payments enabled.

For production, copy `backend/.env.production.example` into your secret/config
system, replace every placeholder, set `PAYMENT_PROVIDER=stripe`, and configure
Stripe to send PaymentIntent webhooks to:

```text
POST https://YOUR_API/api/v1/payments/stripe/webhook
```

Only a verified `payment_intent.succeeded` webhook marks orders paid. The mobile
PaymentSheet callback is not treated as payment proof.

Android releases require a private upload keystore. Copy
`frontend/android/key.properties.example` to
`frontend/android/key.properties` and supply the four values locally or in CI.
Release tasks fail clearly when signing is absent; the example and real
keystores are ignored by Git.

## Frontend Architecture

The Flutter app under `frontend/lib` follows a feature-first clean architecture:

```text
lib/
  core/                     # cross-cutting infrastructure
    constants/              # platform-aware API base URLs, timeouts
    network/                # dioProvider, interceptors, secure storage provider
    router/                 # GoRouter + centralized auth/role redirect guard
    settings/               # theme + EN/TH language state
    theme/                  # Material 3 light/dark themes
    utils/                  # JWT expiry parsing
    widget/                 # shared UI (error/empty states, images, back button)
  features/<feature>/       # auth, product, cart, checkout, seller, admin, profile, home
    model/                  # immutable models with fromJson factories
    repository/             # data layer; receives Dio via constructor
    provider/               # Riverpod state (Notifier / AsyncNotifier / FutureProvider)
    screen/ | widget/       # presentational widgets only
```

Layering rules (enforced by convention and reviewed in tests):

- **Widgets never call Dio or repositories for mutations.** They call notifier
  methods (`AuthNotifier`, `CartNotifier`) or watch `FutureProvider`s.
- **Repositories are constructor-injected** with the shared `Dio` from
  `dioProvider`, so the network layer is mockable in tests
  (`overrideWithValue` a fake repository or a mocked `Dio`).
- **Auth state is a sealed hierarchy** (`AuthInitial` → `Authenticating` /
  `Authenticated` / `Unauthenticated`), making impossible states
  unrepresentable. The GoRouter redirect derives all guarding (splash, login,
  role-based admin routing) from this single source of truth.
- **401 handling is state-driven, not navigation-driven**: the Dio interceptor
  reports unauthorized responses to `AuthNotifier`, which drops the session;
  the router then redirects because it listens to auth state.
- **Cart mutations are optimistic**: `CartNotifier` applies quantity/removal
  changes locally first, replaces them with the server's authoritative cart,
  and rolls back on failure.
- **Tokens live in `flutter_secure_storage`** (Keychain / EncryptedSharedPreferences),
  never in plain SharedPreferences. Post-login deep-link redirects reject
  external URLs (open-redirect protection in `postLoginLocation`).
- **Strict static analysis**: `strict-casts`, `strict-inference`,
  `strict-raw-types`, plus lint rules on top of `flutter_lints`.

## Backend Structure

```mermaid
flowchart TD
    Client["Flutter app\nAndroid / Web / Desktop"] --> Dio["dioProvider\nJWT bearer token interceptor"]
    Dio --> API["Gin API\n/api/v1"]

    API --> Auth["/auth\nregister, login"]
    API --> Users["/users\nprofile, seller apply/approve"]
    API --> Products["/products\nlist, detail, seller CRUD"]
    API --> Cart["/cart\ncart, checkout, buy-now"]
    API --> Seller["/seller\nproducts, orders, stats"]
    API --> Admin["/admin\nstats, users, products, ban, delete"]

    Auth --> UserRepo["UserRepository"]
    Users --> UserRepo
    Products --> ProductRepo["ProductRepository"]
    Cart --> CartRepo["CartRepository"]
    Cart --> OrderRepo["OrderRepository"]
    Seller --> ProductRepo
    Seller --> OrderRepo
    Admin --> UserRepo
    Admin --> ProductRepo
    Admin --> OrderRepo

    UserRepo --> Mongo[("MongoDB")]
    ProductRepo --> Mongo
    CartRepo --> Mongo
    OrderRepo --> Mongo

    Auth -. "JWT roles" .-> Middleware["Auth middleware\nRequireRole"]
    Middleware -. "customer / seller / admin" .-> API
```

Backend code is organized around:

- `backend/cmd/api`: minimal process entrypoint.
- `backend/internal/app`: composition root, reusable router construction, and
  process lifecycle.
- `backend/internal/domain`: storage-neutral models and repository/gateway ports.
- `backend/internal/application/usecase`: application workflows and business rules.
- `backend/internal/adapter/http`: Gin handlers, response contracts, and auth guards.
- `backend/internal/adapter/mongodb`: MongoDB repositories, codecs, and migrations.
- `backend/internal/platform`: configuration, metrics, logging, and tracing.

## Auth and Roles

Users store roles directly:

```json
["customer"]
["customer", "seller"]
["admin"]
```

Seller access requires both:

```text
role contains "seller"
seller_status == "approved"
```

Admin access requires:

```text
role contains "admin"
```

Banned users cannot log in or perform protected actions.

## Run Tests

Backend:

```bash
cd backend
go test ./...
```

The real HTTP + MongoDB integration suite is build-tagged and uses a disposable
single-node replica set:

```powershell
cd backend
.\scripts\test-integration.ps1
```

It covers auth/role/banned-account behavior, product pagination, cart and
checkout transactions, payment/order flows, admin operations pagination, DTO
shape, stable errors, and audit correlation. See
[`backend/docs/integration-testing.md`](backend/docs/integration-testing.md).

Frontend:

```bash
cd frontend
flutter analyze
flutter test --exclude-tags integration
flutter test --tags integration
```

Frontend test suite covers:

- **Provider/unit tests** — `AuthNotifier` login/register/bootstrap flows and
  `CartNotifier` optimistic update + rollback, via `ProviderContainer` with
  repository overrides (no network, no widgets).
- **Widget tests** — cart selection totals, register form input rules, seller
  application navigation.
- **Customer-journey integration test** — login, catalog, product detail,
  cart selection, checkout, mock payment confirmation, and order detail using
  deterministic repository boundaries. A native-device entry also lives under
  `frontend/integration_test/`.
- **Pure logic tests** — router redirect/open-redirect guards, model parsing
  and cart grouping/merging rules.

Angular dashboard:

```bash
cd web_dashboard
npm run check:architecture
npm run check:types
npm run test:coverage
npm run build
npm run e2e
```

The Playwright smoke test exercises admin login, authenticated dashboard
loading, user banning, order filtering, and logout in Chromium.

Docker Compose config:

```bash
docker compose config
```

Production incident tracing and the opt-in Prometheus/Grafana/Jaeger stack are
documented in [`docs/observability-runbook.md`](docs/observability-runbook.md).
Firebase activation for Analytics, Crashlytics, and Performance is documented
in [`docs/firebase-observability-setup.md`](docs/firebase-observability-setup.md).

## Notes

- If Android image picker or permission plugins behave strangely after dependency changes, stop Flutter and run:

```bash
flutter clean
flutter pub get
flutter run
```

- On Windows, plugin builds may require Developer Mode for symlink support:

```powershell
start ms-settings:developers
```
