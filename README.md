# Full-Stack E-Commerce Marketplace

A multi-seller marketplace with a Go/MongoDB API, a Flutter shopping and seller
application, and an Angular operations dashboard. It connects product discovery,
seller storefronts, cart checkout, inventory reservations, payments, order
fulfillment, promotions, customer support, and platform administration.

[Follow Mali’s purchase](docs/concepts.md) · [Run locally](#run-locally) · [Verification](#verification) · [Operations](#operational-documentation) · [Learning guides](#learning-guides)

[![Flutter and Angular connect to Go, backed by a MongoDB replica set, optional Redis and a payment gateway](docs/architecture/system-overview.svg)](docs/architecture/system-overview.svg)

**Start with a question.** [Why did I get two orders?](docs/concepts/order-splitting.md) · [Did the retry charge me twice?](docs/concepts/idempotency.md) · [Who gets the last unit?](docs/concepts/stock-guard.md) · [How does a refund finish?](docs/concepts/refund-reconciliation.md)

The [December 24 review](docs/task-log.md#documentation-review) covers the source and local checks of that day; the [task log](docs/task-log.md) has every change since. The following results are a historical snapshot from **2026-12-07** (including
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
both the nine-tab Flutter admin UI and the Angular control plane. Only an admin
manager can create another admin account or change another administrator's access. Both Flutter dashboards have nine tabs. The [client matrix](docs/feature-map.md#client-capability-matrix) separates customer, shop and operations tools.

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
Angular core declares **^22.3.4** and resolves to **22.3.4**. CI uses Node **24**.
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

### Configuration and troubleshooting

Use [the example](backend/.env.example) for setting names and [Go configuration](backend/internal/platform/config/config.go) for fallback values and production checks. The default API process reads its environment. Compose imports the local backend file and its explicit service environment takes precedence.

| Setting | Built-in behavior | Local or deployment choice |
| --- | --- | --- |
| `APP_ENV`, `APP_ROLE` | dev, all | The [scale overlay](docker-compose.scale.yml) separates api and worker processes behind nginx. |
| `MONGO_URI`, `MONGO_DB` | localhost port 27017, ecommerce | Use the replica-set addresses above for Compose. A failed readiness ping points to MongoDB. |
| `JWT_SECRET` | Development fallback | Set privately before use. Rotation affects admin second-step enrollment. |
| `PAYMENT_PROVIDER` | mock | Production needs Stripe credentials and webhook configuration. Verify the order after a lost response. |
| `EMAIL_PROVIDER`, `PUSH_PROVIDER`, `PARCEL_TRACKER` | log, none, none | Use synthetic data in development. SMTP, FCM and the development-only parcel fake are separate choices. |
| `RATE_LIMIT_REDIS_URL`, `CHAT_EVENTS_REDIS_URL` | Local limits and chat unless configured | Chat defaults to the rate-limit URL. Verify both when multiple instances serve traffic. |
| `OTEL_EXPORTER_OTLP_TRACES_ENDPOINT` | Empty | Set in the Compose environment for trace export. [Monitoring setup](docs/observability-runbook.md) covers the optional profile. |

If the dashboard loads without data, check its [API origin](docs/concepts/api-origin.md) and the API's `/readyz`. If payments succeed while product counters stay stale, check the [worker role](docs/concepts/process-roles.md). See [backup and restore](docs/backup-and-restore.md) for the optional backup profile and separate media considerations.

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
the final state. Sellers enter carrier and tracking details. The optional
development [parcel tracker](docs/concepts/parcel-tracking.md) can follow Demo Express.
When a webhook is missing, the API can also recover a provider payment during
expiry, cancellation or payment retry.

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

## Learning guides

[Read the business walkthrough](docs/concepts.md) or expand an area below. The [complete index](docs/concepts.md#guide-index) also works in readers without collapsible sections.

<details>
<summary>Service boundaries · 8 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [Who decides whether an order can be placed?](docs/concepts/architecture.md) | Gin handler → CartUsecase → Domain contracts |
| [How does a cart get a database and a payment service?](docs/concepts/wiring.md) | MongoDB repositories → Cart dependencies → Cart handler |
| [Can the site answer requests while background work stops?](docs/concepts/process-roles.md) | APP_ROLE → API or worker or both → Selected jobs |
| [Why does a running server refuse traffic?](docs/concepts/readiness.md) | Readiness probe → MongoDB ping → Ready or unavailable |
| [What happens to an in-flight order during restart?](docs/concepts/shutdown.md) | Termination signal → Stop workers and drain → Disconnect and join |
| [Where do large or slow requests stop?](docs/concepts/middleware.md) | Incoming request → Route deadline → Body limit |
| [Why can checkout get a busy response?](docs/concepts/load-shedding.md) | Arrival → Wait for local capacity → Proceed or 503 |
| [How can support identify a failed request?](docs/concepts/api-errors.md) | Rejected input → Error envelope → Form or support reference |

</details>

<details>
<summary>Checkout and stock · 13 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [What does a second tap on Checkout do?](docs/concepts/checkout-state.md) | Tap → Submission flag → Completion or error |
| [Did a timeout create two orders?](docs/concepts/idempotency.md) | Same selection → Customer and key lookup → Replay or conflict |
| [Why did one basket produce two orders?](docs/concepts/order-splitting.md) | Selected lines → Group by seller → One order per shop |
| [Can stock disappear without an order?](docs/concepts/transactions.md) | Reserve and log → Apply discounts and shipping → Save orders and cart |
| [Who gets the last unit?](docs/concepts/stock-guard.md) | Requested quantity → Conditional decrement → Reserve or reject |
| [Can two carts lock the same products in opposite order?](docs/concepts/product-turns.md) | Sort unique IDs → Take local turns → Proceed or release |
| [When may the next buyer proceed?](docs/concepts/commit-acknowledgement.md) | Primary commit → Release local turn → Wait for majority |
| [Why reject a price of 10.005 baht?](docs/concepts/money.md) | Baht input → Whole satang → Shipping and total |
| [Can a shop close after I add a product?](docs/concepts/shipping.md) | Apply coupons → Read shop rates → Fee or holiday refusal |
| [Can two customers claim the last discounted unit?](docs/concepts/flash-sales.md) | Stock reserved → Claim limited units → Redeem or release |
| [Does editing my address change yesterday's parcel?](docs/concepts/address-snapshots.md) | Choose owned address → Copy shipping details → Pending order |
| [Who funds a discount across two shops?](docs/concepts/coupon-stacking.md) | Reserve eligible discounts → Allocate to orders → Add shipping |
| [Will a past order be charged again immediately?](docs/concepts/buy-again.md) | Past order → Check remaining capacity → Update cart |

</details>

<details>
<summary>Payments and recovery · 6 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [Why is an order visible after the payment sheet failed?](docs/concepts/payment-preparation.md) | Saved checkout → Prepare payment → Session or closed |
| [Can repeated provider callbacks pay twice?](docs/concepts/webhooks.md) | Parse signed event → Record receipt → Apply once or ignore |
| [What makes an order paid?](docs/concepts/settlement.md) | Match reference and THB amount → Commit reservations → Transition pending checkout |
| [What if payment succeeds just before the hold expires?](docs/concepts/expiry.md) | Expired hold → Consult provider → Recover or continue cancellation |
| [Why is the sold count behind a paid order?](docs/concepts/sales-projection.md) | Paid order → Pending sales event → Worker updates counts |
| [Why is the receipt button unavailable?](docs/concepts/receipts.md) | Owner lookup → Payment eligibility → Private PDF |

</details>

<details>
<summary>Fulfillment and accounting · 6 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [Who marks a parcel delivered?](docs/concepts/parcel-tracking.md) | Carrier events → Fulfillment transition → Seller sale |
| [How much comes back for one returned item?](docs/concepts/returns.md) | Paid and delivered → Eligible lines → Refund less discount share |
| [Can a shop put the same return back twice?](docs/concepts/restocking.md) | Received refund return → Mark once → Restore inventory and ledger |
| [What if the refund confirmation never arrives?](docs/concepts/refund-reconciliation.md) | Lease a request → Ask provider → Reconcile or reschedule |
| [When does a sale become withdrawable?](docs/concepts/seller-ledger.md) | Delivered sale → Hold and adjustments → Available balance |
| [Which day gets a late-night sale?](docs/concepts/sales-report.md) | Bangkok dates → UTC window → Daily totals |

</details>

<details>
<summary>Identity and privacy · 9 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [Why can a correct password still fail?](docs/concepts/login.md) | Password comparison → Account and second step → Issue session |
| [Why is a recently accepted authenticator code refused?](docs/concepts/two-factor.md) | Claim attempt → Time step or recovery code → Consume once |
| [Does an old access token keep working after a ban?](docs/concepts/bearer-auth.md) | Bearer token → Signature and identity → Current account |
| [Why can a repeated refresh sign me out?](docs/concepts/refresh.md) | Lookup token hash → Reject reuse or revoke → New pair |
| [Does the email response mean an account exists?](docs/concepts/password-reset.md) | Well-formed email → Generic acceptance → Bounded code check |
| [Can any signed-in user edit a shop?](docs/concepts/permissions.md) | Authenticated account → Seller role → Approved seller |
| [Can a manager promote their own account?](docs/concepts/admin-access.md) | Manager request → Target and password checks → Audit change |
| [What can a customer download about themselves?](docs/concepts/privacy-export.md) | Policy acceptance → Account activity → Versioned export |
| [Can I close my account with a pending order?](docs/concepts/erasure.md) | Password and eligibility → Transactional erasure → Photo cleanup |

</details>

<details>
<summary>Catalog and seller tools · 15 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [Why can part of a Thai name match?](docs/concepts/thai-search.md) | Split terms → Literal Thai match → Weighted relevance |
| [Why does the app wait before suggesting products?](docs/concepts/suggestions.md) | Typing pause → Validate length → Products and shops |
| [Can one basket reveal what another person bought?](docs/concepts/recommendations.md) | Paid baskets → Distinct customers → Eligible related items |
| [How can a limited coupon survive simultaneous checkouts?](docs/concepts/coupons.md) | Create counter if missing → Compare reserved plus used → Claim allowance |
| [Can a seller preview a CSV before publishing?](docs/concepts/product-import.md) | Preview rows → Shop lock → Insert valid products |
| [Can yesterday's spreadsheet undo today's sales?](docs/concepts/inventory-file.md) | Compare original stock → Reject stale edit or update → Queue price changes |
| [Will repeated stock checks send duplicate alerts?](docs/concepts/restock-alerts.md) | Sold-out subscription → Worker sees stock → Deduplicated notice |
| [Can a shop vote for its own review?](docs/concepts/review-votes.md) | Check author and shop → Write vote and count → Public helpful total |
| [Will editing a shop reply notify the buyer again?](docs/concepts/review-replies.md) | Shop ownership → Save one reply → Notify on first reply |
| [Can a user report somebody else's private chat?](docs/concepts/moderation.md) | Reported message → Check participation → Accept or conceal |
| [Does sorting by stars remove poorly rated products?](docs/concepts/rating-filter.md) | Minimum stars → Validate integer → Filter before paging |
| [Can I keep asking a shop the same public question?](docs/concepts/product-questions.md) | Signed-in asker → Check ownership and open count → Shop answer |
| [Can another customer continue my support ticket?](docs/concepts/support.md) | Find ticket → Check owner → Append if open |
| [What does a product photo store in MongoDB?](docs/concepts/media.md) | Process JPEG → Thumbnail then full image → Return references |
| [What remains after a moderator removes a chat message?](docs/concepts/audit.md) | Reason and audit → Remove and resolve → Refresh open chat |

</details>

<details>
<summary>Messaging and delivery · 8 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [Why does the shop get just one notification for several messages?](docs/concepts/chat.md) | Participant and block checks → Commit message → Notify first unread |
| [How does an open chat catch up after losing Wi-Fi?](docs/concepts/live-chat.md) | Changed event or disconnect → Read newest page → Reconnect after loss |
| [What if the two chat participants use different API replicas?](docs/concepts/pubsub.md) | Committed change → Redis channel → Instance subscribers |
| [Why does a sixth chat window stop updating?](docs/concepts/stream-limits.md) | Acquire account slot → Watch chat → Release or expire |
| [How does a product change reach many shoppers?](docs/concepts/outbox.md) | Save product and event → Worker delivers → Mark complete |
| [What happens when a notification keeps failing?](docs/concepts/dead-letters.md) | Failed fanout → Back off → Retry or dead letter |
| [Can a paid order exist without a confirmation email?](docs/concepts/order-email.md) | Stored notification → Verified address and preference → Send and record |
| [Why is there an inbox item but no phone alert?](docs/concepts/push.md) | Queued notification → Preference check → Device delivery |

</details>

<details>
<summary>Client behavior · 10 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [Can a guest open a shared product?](docs/concepts/routing.md) | Incoming location → Session redirect policy → Public page or sign-in |
| [What if several app requests expire together?](docs/concepts/dio.md) | Unauthorized response → Share refresh future → Retry or sign out |
| [Can a late page overwrite a new search?](docs/concepts/paging.md) | Load more → Check current list → Append unseen IDs |
| [How soon will a pending purchase update?](docs/concepts/order-polling.md) | Read order → Choose active delay → Refresh status and detail |
| [How does a Thai product name display in English mode?](docs/concepts/localization.md) | Language and theme → Text styles → Per-character fallback |
| [How does a seller see a different dashboard from an admin?](docs/concepts/dashboard.md) | AuthStore → Role branch → Admin seller or login |
| [Why can a dashboard count differ from the database total?](docs/concepts/signals.md) | Loaded users → Computed signals → Rows keyed by ID |
| [Why does typing wait before the users table changes?](docs/concepts/admin-search.md) | Typing → 350 ms pause → Filtered server page |
| [Where does the dashboard get its authorization header?](docs/concepts/browser-session.md) | Browser storage → HTTP interceptor → Bearer request |
| [Why does a deployed dashboard contact the wrong server?](docs/concepts/api-origin.md) | Runtime configuration → Local or same-origin fallback → HTTP client |

</details>

<details>
<summary>Storage and performance · 9 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [What stops two starting replicas applying the same upgrade?](docs/concepts/migrations.md) | Acquire lease → Apply pending versions → Record success |
| [Can adding API replicas overload MongoDB?](docs/concepts/connection-pool.md) | Process starts → Mongo client pool → Server selection |
| [Why might a large basket be slower than a product list?](docs/concepts/batch-reads.md) | Product IDs → Batch read or per-line lookup → Fresh stock decisions |
| [Why does the catalog return fewer rows than an admin list?](docs/concepts/catalog-pages.md) | Validate limit → Sort and skip → Catalog page |
| [Can two visitors share the same catalog response?](docs/concepts/public-cache.md) | Public GET → URI lookup → Hit or coordinated miss |
| [Can an older read refill the cache after an edit?](docs/concepts/cache-invalidation.md) | Write invalidates → Generation changes → Discard old fill |
| [Do two replicas double the request budget?](docs/concepts/rate-limits.md) | Incoming request → Shared bucket → Local fallback on error |
| [Who spends the last request token?](docs/concepts/redis-buckets.md) | Redis clock → Refill and spend → Save with expiry |
| [Why might Stripe receive no request during an outage?](docs/concepts/circuit-breaker.md) | Repeated provider failures → Temporarily open → One trial call |

</details>

<details>
<summary>Deployment and recovery · 4 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [Why does the host database URL fail in a container?](docs/concepts/compose.md) | Host port or service DNS → Mongo replica set → API transactions |
| [Does the runtime carry the compiler?](docs/concepts/container-image.md) | Go build stage → Copy server → Unprivileged runtime |
| [Can a proxy retry a busy checkout?](docs/concepts/load-balancing.md) | nginx → API replica → Response or limited failover |
| [How do we distinguish an archive from a usable backup?](docs/concepts/backups.md) | Dump with oplog → Verify scratch restore → Keep and rotate |

</details>

<details>
<summary>Observability · 7 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [How can an operator follow one failed request?](docs/concepts/request-logs.md) | Request context → Structured fields → Search by reference |
| [Why can last month's incident be missing from Grafana?](docs/concepts/log-retention.md) | Selected containers → Alloy processing → Loki retention |
| [Why is a trace ID missing in Jaeger?](docs/concepts/trace-sampling.md) | Span context → Sampling decision → Optional OTLP export |
| [How does monitoring notice a lost replica?](docs/concepts/discovery.md) | DNS discovery → Scrape metrics → Check for any healthy API |
| [How slow is the slowest five percent of requests?](docs/concepts/latency.md) | Histogram buckets → Five-minute p95 → Persistent warning |
| [Why does monitoring warn about a paid order?](docs/concepts/missing-webhooks.md) | Provider lookup → Recovered payment → Warning over one hour |
| [Why did several alerts produce fewer messages?](docs/concepts/alert-routing.md) | Firing rules → Group and inhibit → Local mailbox |

</details>

<details>
<summary>Verification and delivery · 7 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [What must a checkout client send?](docs/concepts/api-contract.md) | Versioned POST → Validate retry key → Bind optional selection |
| [Does a passing unit suite cover real database behavior?](docs/concepts/backend-ci.md) | Race and coverage tests → Disposable services → Tagged packages |
| [Does a green widget test demonstrate native checkout?](docs/concepts/flutter-ci.md) | Analyze and test → Deterministic journey → Emulator harness |
| [Can a green browser test coexist with API errors?](docs/concepts/browser-tests.md) | Chromium smoke tests → Isolated API → Opt-in real journey |
| [What can block the dashboard build?](docs/concepts/quality-gates.md) | Tests and coverage → Build budgets → Review artifact |
| [Which checks run when dependencies stay unchanged?](docs/concepts/security-scans.md) | Push PR or schedule → History and API image → Periodic service report |
| [Can a fast checkout still oversell?](docs/concepts/load-tests.md) | Concurrent purchases → Measure latency → Reconcile units |

</details>

<details>
<summary>Client integration and release · 8 guides</summary>

| Guide | Follow the decision |
| --- | --- |
| [Why does a browser block an API call that works from a terminal?](docs/concepts/cors.md) | Browser origin → Allowed methods and headers → Readable response |
| [Why does a second field appear after sign-in?](docs/concepts/login-form.md) | Submit form → Inspect error code → Request second factor |
| [What if a shop name looks like a spreadsheet formula?](docs/concepts/csv-export.md) | Report values → Guard text and quote fields → CSV rows |
| [Why did the shopping tabs disappear while scrolling?](docs/concepts/floating-tabs.md) | Vertical scroll → Choose bar visibility → Keep final row reachable |
| [Will a narrow screen still have usable controls?](docs/concepts/accessibility.md) | Window width → Adapt layout → Check semantics and contrast |
| [Why can the emulator reach a server that the browser cannot?](docs/concepts/mobile-endpoints.md) | Explicit build URL → Environment checks → Platform fallback in development |
| [Does every app session appear in Firebase?](docs/concepts/mobile-telemetry.md) | Enabled and initialized → Record API attributes → Submit trace |
| [Does a successful mobile build put the app in a store?](docs/concepts/release-builds.md) | Workflow trigger → Build platform artifact → Verify output |

</details>
