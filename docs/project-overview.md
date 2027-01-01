# Project purpose, structure, and current status

[Current walkthrough](concepts.md) · [December 24 review](task-log.md#documentation-review)

Earlier verified local snapshot: **2026-12-11 (Asia/Bangkok)**.
Repository: `C:/projects/Fullstack_ecommerceApp`.
Branch: `main` (pushed to `origin/main` through `70a4647` on 2026-12-11;
later local commits are listed by `git log origin/main..main`).

This guide records the implemented project and previously recorded local checks.
The documentation review on 2026-11-07 inspected current source; the earlier
application test results below are retained as historical evidence. It does not
assert that a production deployment exists or that every
implemented screen has been exercised against a real backend.

Read the [detailed feature and source map](feature-map.md) for per-feature
ownership, client differences, exact route groups, persistence and migrations.

## Purpose and product boundaries

The project is a multi-seller commerce application: customers discover and buy
products; sellers manage supply and fulfillment; platform operators manage trust,
promotions, support, refunds, and operational exceptions.

The implementation also demonstrates feature ownership and dependency boundaries
across three clients/services. It combines interactive shopping features with the
backend controls needed to handle payment retries, temporary stock holds,
notification delivery, auditability, and recovery after a process restart.

| Surface | Responsibility | Boundary |
| --- | --- | --- |
| Go API | Authoritative business rules, access checks, persistence, payments, recovery | Clients do not decide payment success or inventory truth |
| Flutter | Customer journeys, seller tools, localized UI, Flutter admin screens | Generated Riverpod providers coordinate state; repositories own HTTP |
| Angular | Admin operations and a seller inventory-ledger surface | It is not a second full customer shopping application |
| MongoDB | Marketplace data, transactions, indexes, validators, durable receipts/outbox | Transactional checkout needs a replica set |
| Monitoring | Prometheus metrics/alerts, Alertmanager, Loki logs, Grafana dashboard, Jaeger traces | Exercised locally with a failure drill on 2026-12-23; no real alert receiver is configured |

## Roles and implemented capabilities

| Actor | Implemented capabilities |
| --- | --- |
| Visitor | Browse products, running flash sales, reviews, product Q&A, public storefronts and vouchers; open shared product/seller links and read the privacy policy |
| Customer | Register/login/refresh/logout, password change/reset, email verification, profile & photo upload, address book, privacy consents/personal-data export/account deletion, cart/buy-now, per-shop shipping quotes, checkout, orders/timeline/PDF receipts, unpaid-order pay-again/cancel, wishlist, back-in-stock alerts, product questions, recently viewed, promotion quotes, follows, notifications, support, refund requests |
| Approved seller | Product & image management, paid-order fulfillment with recipient label copy, storefront & shipping-rate editing, coupons, flash sales, customer Q&A inbox, restock demand, statistics/analytics, inventory movement history |
| Admin | User/product/question/flash-sale moderation, seller approval, order/payment filters, reservation issues, campaigns and redemptions, support/refund queues, audit investigation |
| Admin manager | Admin capabilities plus bounded creation of standard admin accounts, audited access changes and second-step resets for other administrators |

Seller API access checks both seller role and approval status.
Admin-account creation additionally requires `admin_manager`.
The Flutter router sends admins to `/admin`; public marketplace links are an
explicit exception to its management-only routing.
Role enforcement remains on the API as well as in client navigation.

The capabilities above describe the system as a whole. Flutter's admin screen
now has nine tabs (users, products, orders, support, refunds, questions,
reports, flash sales and returns). Angular supplies those workflows plus monitoring
summary, coupons/redemptions, reservation issues, audit log, the Sales
dashboard, payouts and manager-only administrator controls.
Angular's seller surface exposes the inventory movement ledger and a
restock-demand card; the other seller tools live in Flutter. Anonymous Flutter
navigation permits `/products/:id`, `/sellers/:seller`, `/forgot-password` and
`/privacy-policy`; `/home` still redirects to login even though the API catalog
is public. See the [client matrix](feature-map.md#client-capability-matrix).

Features visible in source are not all equivalent to tested journeys.
The Android real-backend checks cover authentication plus UI registration,
shopping, stock rejection/retry, mock payment, persisted order history and logout.
The Angular real-backend test covers admin authentication and persisted banning.
The wider commerce workflows also have backend integration and deterministic
Flutter client tests. External Stripe and physical-device purchase/refund
verification remain separate from the emulator's mock-payment journey.

## System flow

~~~mermaid
flowchart LR
  F[Flutter shopping and seller app] --> H[Go HTTP adapters]
  A[Angular operations dashboard] --> H
  H --> U[Application use cases]
  U --> P[Domain ports and models]
  U --> M[MongoDB adapters]
  M --> DB[(MongoDB replica set)]
  U --> G[Payment gateway adapter]
  G --> S[Stripe or development mock]
  S -->|Stripe only| W[Verified webhook handler]
  W --> U
  R[Managed recovery workers] --> U
~~~

`backend/internal/app/application.go` composes concrete repositories, gateways,
use cases, handlers, middleware, routes, and workers.
`backend/internal/app/app.go` owns configuration, tracing setup, connection,
migrations, HTTP server lifecycle, and coordinated worker shutdown.

## Source structure and ownership

| Path | Purpose |
| --- | --- |
| `backend/cmd/api/main.go` | Minimal API executable entrypoint |
| `backend/internal/domain/model/` | Business entities and storage-neutral IDs |
| `backend/internal/domain/ports.go` | Repository, transaction, payment/refund contracts |
| `backend/internal/domain/errors.go` | Business error vocabulary |
| `backend/internal/application/usecase/` | Auth, cart, checkout, orders, payment, reservations, growth, seller, admin and recovery rules |
| `backend/internal/adapter/http/` | Gin handlers, HTTP error mapping, auth/rate-limit/observability middleware |
| `backend/internal/adapter/mongodb/` | ObjectID/document codecs, connection, migrations, repository/transaction implementations |
| `backend/internal/adapter/payment/` | Mock and Stripe payment/refund adapters |
| `backend/internal/adapter/{email,imaging,storage,receipt,push,redisratelimit}/` | SMTP/log account email, JPEG image processor, S3/local media store, HarfBuzz PDF receipt renderer, FCM/log push senders, Redis shared rate-limit store |
| `backend/internal/platform/` | Environment configuration, metrics, structured logging and tracing |
| `backend/internal/architecture/` | Automated package-boundary rules |
| `backend/api/openapi.yaml` | Versioned API contract |
| `backend/scripts/` and `backend/testdata/` | Disposable MongoDB and Redis integration harness |
| `frontend/lib/core/` | Config, networking, paging, feedback, push gateway, storage datasources, session, routing, settings, theme/UI, extensions, sharing, telemetry, test keys |
| `frontend/lib/features/` | 19 feature roots listed in the [Flutter map](feature-map.md#flutter-features-and-navigation), including chat, payouts, recommendations, returns and vouchers |
| `frontend/lib/l10n/` | English/Thai ARB resources and generated localization code |
| `frontend/test/` and `frontend/integration_test/` | Unit/widget/provider/boundary tests and native journeys |
| `frontend/test_driver/shopping_driver.dart` | Host driver for native shopping screenshots/results |
| `web_dashboard/src/app/core/` | Token storage, runtime API configuration, HTTP envelopes/interceptor/errors |
| `web_dashboard/src/app/shared/domain/` | Cross-feature types |
| `web_dashboard/src/app/features/` | Auth, admin operations, seller inventory; each separates domain/data-access/application/presentation |
| `web_dashboard/tools/check-architecture.mjs` | Angular dependency-boundary enforcement |
| `web_dashboard/e2e/` | Intercepted browser smoke and opt-in real-backend journey |
| `testdata/docker-compose.e2e.yml` | Shared disposable API and MongoDB fixture |
| `monitoring/` | Prometheus, Alertmanager, Loki, Alloy and Grafana configuration, `check.sh` validators, `drill.mjs` failure drill |
| `.github/workflows/` | Stack-specific CI, including real-backend journeys |
| `docs/` | Cross-stack product, deployment, operations and verification records |

Go domain/application packages do not depend on Gin or MongoDB.
Adapters translate external concerns into domain contracts; the composition root
is allowed to know concrete implementations.
Flutter features use `data/`, `domain/`, and `presentation/` folders.
Generated providers/routes stay with their source declarations.
Angular uses standalone OnPush components and signal stores, with the root shell
composing auth, admin and seller surfaces.
Architecture tests/checks enforce these boundaries.

## Checkout, payments, and recovery

1. The authenticated customer checks out cart items or buys a product directly.
   Repository transactions reserve stock, create a checkout request and pending
   orders grouped by seller, and record inventory movements.
2. Canonical monetary fields use integer satang. Clients display baht and retain
   compatibility parsing where supported; payment amounts come from server rules.
3. The client receives a payment session and presents Stripe PaymentSheet, or the
   explicit development mock flow.
4. A verified payment event commits the reservation and marks associated orders
   paid. Durable event receipts and idempotency keys prevent duplicate application.
   A successful client callback alone is not proof of payment.
5. Failed, expired or customer-cancelled unpaid reservations are released and
   stock is restored; customers can also pay again before expiry.
   Active reservation expiry and terminal audit cleanup use different fields;
   a TTL deletion must not replace the stock-release workflow.
6. Sellers move paid orders through fulfillment. Carrier/tracking values are
   seller-entered; carrier-webhook tracking is a remaining integration.
7. Customer refund requests enter the admin workflow. Approval submits a provider
   refund with a stable idempotency key and leaves it awaiting provider outcome.
   Signed provider events or reconciliation determine completion/failure.

The [composition root](../backend/internal/app/application.go) separates
process-local chat and optional email queue work from background jobs.
The [process role](concepts/process-roles.md) determines whether this instance
runs the background list below.

| Worker | Purpose |
| --- | --- |
| Notification fanout | Process durable follower and wishlist delivery work |
| Reservation expiry | Cancel unpaid provider intents, release overdue holds and reconcile stock/checkout state |
| Restock-alert sweep | Notify waiting subscribers once when a sold-out product regains stock |
| Sales projection | Add paid checkouts to `sold_count` (the popularity sort), one write per product and sweep (`SALES_PROJECTION_SWEEP_SECONDS`, 5) |
| Parcel tracking (when `PARCEL_TRACKER` is set) | Ask the carrier about shipped parcels, keep their steps, deliver the order (`PARCEL_SWEEP_SECONDS`, 30) |
| Refund reconciliation | Lease due refunds, check provider identity/state, retry with backoff and reconcile orders |
| Media backfill | Idempotently migrate legacy inline base64 images to `ImageStore` references on startup |
| Payout backfill | Reconstruct missing seller ledger entries for historical sales and refunds |
| Low stock, review reminders, planned products | Tell sellers about low stock, remind customers once to review, put products on sale at their time |
| Order email | Deliver eligible queued updates to verified addresses under the current preference |
| Push delivery (when `PUSH_PROVIDER` is `log`/`fcm`) | Lease pending `notifications`, enforce category preferences, deliver to registered device tokens, and prune rejected tokens |

The inventory ledger distinguishes reserved, released, committed and restocked units. The separate seller ledger records earnings and reversals.
A commit movement has zero stock delta because reservation already reduced the
available stock. Admin reservation views distinguish recently expired work from
stuck holds requiring investigation.

## API, security, and configuration

Business API prefix: `/api/v1`. Main groups include `auth`, `users`, `flash-sales`,
`products`, `sellers`, `cart`, `orders`, `refund-requests`, `wishlist`,
`returns`, `conversations`, `recommendations`, `recently-viewed`, `promotions`, `notifications`, `support`, `seller`, and `admin`.

`/healthz`, `/readyz`, and `/metrics` sit outside that prefix.
Product/seller landing pages and platform association files are also root routes.
Read [OpenAPI](../backend/api/openapi.yaml) and
[route registration](../backend/internal/app/application.go) for exact endpoints.

Errors carry `error`, `code`, `request_id`, and `trace_id`; validation may return
a field-message map in `error`. Unknown internal failures return a generic message.
JWT/session handling, banned-account checks and role/ownership validation belong
to the server. Flutter token persistence uses secure storage.

`backend/.env` is local and ignored. Environment templates contain placeholders.
The development template's host Mongo URI must be changed to the Compose service
address when running the API inside Docker.
Production configuration rejects mock payments and requires production settings,
including SMTP account email (`EMAIL_PROVIDER=smtp`, `SMTP_HOST`, `SMTP_PORT`,
a real `EMAIL_FROM`); the development `log` email provider is rejected because
it writes live reset and verification codes to the API log.
Firebase telemetry is opt-in and requires platform identifiers.
Deep-link release configuration needs real domains, app identities and certificates.
Android release signing requires a private keystore supplied outside Git.
`.github/workflows/android-release.yml` builds a signed, obfuscated App
Bundle when started by hand or for a `v*` tag: it decodes the upload keystore
from repository secrets into the runner's temp directory, writes
`android/key.properties`, merges release URLs (and optional Firebase values)
from repository variables into `env/prod.json`, verifies the bundle signature
with `jarsigner`, prints the upload certificate's SHA-256 for `assetlinks.json`
and uploads the bundle with its symbol files. The header of the workflow lists
the secrets and variables; it fails early when any is missing or a URL is a
placeholder. To create an upload key:

~~~powershell
keytool -genkeypair -v -keystore upload-keystore.jks -keyalg RSA -keysize 4096 -validity 10000 -alias upload
~~~

Keep the keystore and its passwords in a password manager; the repository
secret holds its base64 (`[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks"))`).
Enrol the app in Play App Signing so a lost upload key can be reset.
On 2026-12-10 a local `flutter build appbundle --release --obfuscate` with a
throwaway upload key, `ANDROID_APP_ID` and `MARKETPLACE_LINK_HOST` set produced
a 70.6 MB bundle that `jarsigner -verify` accepted, signed by that key (not the
debug key). The workflow itself passed actionlint but has not run on GitHub:
it needs the repository secrets and variables first, and a Play upload was
not attempted.

## Runtime and tooling snapshot

| Item | Observed version or declaration |
| --- | --- |
| Go module / selected toolchain | `1.26.10` / `go1.26.12` |
| Gin / MongoDB driver / Stripe Go module | `v1.12.0` / `v2.11.0` / `v85.2.0` |
| Locally exercised Flutter / Dart | `3.50.2` / `3.14.2` |
| Flutter Riverpod / annotations / generator, locked | `3.5.0` / `4.0.8` / `4.0.10` |
| GoRouter / builder, locked | `18.2.1` / `4.5.5` |
| Dio / secure storage / Stripe Flutter, locked | `5.11.1` / `11.2.0` / `16.0.0` |
| Angular declaration / TypeScript declaration | `^22.3.4` / `~6.0.2` (Angular 22.3 needs <6.1) |
| Android project AGP / Kotlin / Gradle / NDK | `9.3.1` / AGP built-in Kotlin (`android.builtInKotlin=true`, no KGP) / `9.5.0` / `flutter.ndkVersion` (`28.2.13676358` on Flutter 3.50.2) |
| Android compile / target SDK | `37` (`permission_handler` 13 needs it) / `flutter.targetSdkVersion` (`36`) |

These are repository/local observations, not claims about latest upstream releases.
The `source_helper` override that Dart 3.12 needed was removed with the
Flutter 3.50 upgrade; [pubspec.yaml](../frontend/pubspec.yaml) has no overrides.

## Verification and current results

The following checks passed during local validation on 2026-11-07. They are
recorded evidence from the implementation/UI/Android work, not tests rerun for
this documentation-only refresh.

| Area | Result and scope |
| --- | --- |
| Go | Unit/package tests, vet and build passed |
| MongoDB integration | Build-tagged production-router tests passed using a disposable replica set; includes authorization, checkout/orders, concurrency, indexes and recovery contracts |
| Flutter static/client tests | `dart analyze`: no issues; 205 tests passed, including the deterministic customer journey |
| Android real backend | API 36 emulator passed English auth plus Thai shopping at native 200% font scale: registration, keyboard-open forms, cart, stock rejection/retry, paid mock order, persisted history after login and logout |
| Angular | Architecture/types passed; 16 files / 52 unit tests passed; production build passed |
| Angular coverage | Statements 91.13%, branches 87.97%, functions 86.54%, lines 90.87%; configured aggregate minimums are 85% |
| Angular browser smoke | Six intercepted-response browser tests passed, including five responsive viewport cases; one opt-in real-backend test skipped in that run |
| Angular real backend | Chromium login, persisted user-ban update, cleanup/unban and logout passed |
| Compose | Root, backend integration, and shared E2E configurations validated |
| Git | Seven implementation commits plus `02fa3a0` (Flutter UI), `50735da` (Angular UI), and `e4a95ff` (documentation); the Android follow-up was later committed as `9d2bb04`; no push performed |

The backend integration script creates and cleans its isolated database service.

### Password change and address book — 2026-11-30

Committed as `96c0be3` on top of `9d2bb04`. These checks ran for that work:

| Area | Result and scope |
| --- | --- |
| Go | gofmt, `go vet` (default and `integration` tags), build and unit tests passed |
| MongoDB integration | Full build-tagged suite passed on a disposable replica set, including password change ending other sessions, address-book CRUD with checkout snapshots and legacy profile sync, and migration v17 run twice |
| OpenAPI | YAML parsed and every `$ref` resolved; no OpenAPI linter is installed locally |
| Flutter | `dart analyze`: no issues; 225 tests passed; the deterministic customer journey asserts checkout sends the default `address_id` |
| Android commit alone | `9d2bb04` was checked in a separate worktree: `dart analyze` clean, 204 tests plus the journey passed |

Not run for this work: native Android shopping (seeded users exercise the
legacy-address checkout path, which has no native evidence yet), Angular suites
(no Angular code changed) and any remote CI.

### Emailed codes: password reset and email verification — 2026-11-30

Committed as `b9f2c9c` on top of `96c0be3`. Customers can reset a forgotten password
and verify their email with 6-digit emailed codes; seller applications require
a verified email.

| Area | Result and scope |
| --- | --- |
| Go | Unit tests for the account use case (single use, 5-attempt limit, expiry, resend cooldown, no account disclosure), config checks and the SMTP adapter against an in-process SMTP server |
| MongoDB integration | Full suite passed, including reset ending other sessions, verification gating seller applications, the 429 resend cooldown and a resend replacing the stored code (migration v18 indexes) |
| OpenAPI | YAML parsed and every `$ref` resolved |
| Flutter | `dart analyze`: no issues; 235 tests plus the deterministic journey, including the forgot-password and verify-email screens at 320 px in Thai at 200% text |

Not verified: delivery through a real SMTP provider, native Android runs of
these screens, and any remote CI.

### Customer account deletion — 2026-11-30

Committed together with this section (see `git log`). `DELETE /users/me` re-checks the password
and is refused for open orders or refunds, sellers and admins. One transaction
anonymizes the user (the email becomes reusable), deletes sessions, codes,
cart, wishlist, recently viewed, follows and notifications with counter
adjustments, and keeps orders and reviews as "Deleted user" without the phone.

| Area | Result and scope |
| --- | --- |
| Go | Use-case table tests for every refusal and the transactional erasure; middleware rejects deleted accounts |
| MongoDB integration | Full suite passed, including the erasure across collections, wishlist and follower counters, the anonymized retained order, a reused email and rejected tokens |
| Flutter | `dart analyze`: no issues; 239 tests plus the journey, including the delete-account screen at 320 px in Thai at 200% text |

Not verified: native Android runs and remote CI. Seller offboarding is a
support process, not an in-app flow.

### Privacy consents and personal-data export — 2026-11-30

Registration must send `accept_privacy_policy: true` with the current
`privacy_policy_version` (`model.PrivacyPolicyVersion`, mirrored by Flutter
`privacyPolicyVersion`); an older version is a validation error. Marketing
consent is a separate, optional choice that starts off. Each purpose is stored
on the user as its latest choice with time and version, and
`GET`/`PUT /users/me/consents` reads and changes it; accounts created earlier
report the policy as not accepted, and the Flutter profile asks them to review
it without blocking anything. `GET /users/me/export` returns profile, address
book, consents, orders, refunds, tickets, reviews, wishlist, recently viewed,
follows and notifications; Flutter shares it as a JSON file. Deletion clears
the consents.

The policy text in the app is a draft written for this project. The operator
must replace it with a reviewed policy, and bump both version constants
together, before release.

| Area | Result and scope |
| --- | --- |
| Go | Unit tests for registration consent, version checks, consent updates, a legacy account and the export (no password hash, lists never null); handler validation; consent codec round trip |
| MongoDB integration | Full suite passed, including consents after registration, marketing opt-in, rejected requests, a legacy account accepting the policy, the export across collections with `no-store`, another customer's export staying empty, and deletion clearing consents |
| OpenAPI | YAML parsed and every `$ref` resolved |
| Flutter | `dart analyze`: no issues; 255 tests plus the journey, including registration requiring the policy, the Privacy & data and policy screens at 320 px in Thai at 200% text, and the profile banner |

Not verified: native Android runs, the real platform share sheet (tests use a
fake share gateway) and remote CI. Nothing sends marketing messages yet; the
consent is recorded for when something does.

### Cancel and pay again for unpaid orders — 2026-11-30

An order still awaiting payment now has two customer actions on its detail
screen. **Pay now** calls `POST /orders/{id}/payment`, which returns the
existing payment session of the checkout that created the order (the same
payment intent), so a customer who closed the payment sheet can finish before
the reservation countdown runs out. **Cancel order** calls
`POST /orders/{id}/cancel`, which cancels that checkout through the same path
as an expiry: reserved stock is released with ledger reason
`customer_cancelled`, coupons are returned and the orders become
`cancelled`/`failed`. A checkout makes one order per seller, so both actions
cover all of them; the confirmation dialog says so when there is more than one.

For Stripe, cancel reads the payment intent first: a cancelled intent is
fine, a `processing`, `requires_capture` or `succeeded` intent is refused with
409 `payment_in_progress` (the webhook then decides the order), anything else
is cancelled at Stripe before stock is released. An order that is paid, or
already cancelled/expired, is refused with 409 `order_not_pending`;
cancelling an already cancelled order succeeds. Checkout status now includes
`order_ids`.

| Area | Result and scope |
| --- | --- |
| Go | Unit tests for cancelling a two-order checkout (stock, reservations, coupons, provider cancel once, repeat cancel), a checkout without an intent, a payment in progress, a paid order, another customer, pay-again reusing one intent and an expired checkout; Stripe gateway cancel per intent status |
| MongoDB integration | Full suite passed, including pay-again reusing the session, owner-only cancel, restored stock, a `customer_cancelled` release movement, refusing payment after cancel, and refusing cancel after payment |
| OpenAPI | YAML parsed and every `$ref` resolved |
| Flutter | `dart analyze`: no issues; 265 tests plus the journey, including pay-again with the mock provider, a closed payment sheet, the multi-order warning, keeping the order, refused requests and the card and dialog at 320 px in Thai at 200% text |

Not verified: a real Stripe intent cancel (the gateway is tested with stubbed
Stripe calls), native Android and remote CI.

Expiry now cancels the Stripe intent too (2026-12-01). The expiry worker, and
pay-again or mock confirmation on an expired checkout, cancel the provider
payment before releasing stock. If the provider is processing or has completed
the payment, expiry is deferred and the stock stays reserved until the webhook
decides; pay-again then answers 409 `payment_in_progress`. A provider error
leaves the checkout pending and the next 15-second sweep retries. Unit tests
cover all four paths, including a late success webhook still paying the order;
the integration suite passed with the mock provider, whose cancel is a no-op,
so a real Stripe expiry cancel is not verified.

### Image storage outside MongoDB — 2026-12-01

Product photos and profile photos were base64 data URLs inside documents (and
copied into cart, order and checkout snapshots). They are now files:
`POST /seller/images` (approved sellers) and `POST /users/me/profile-image`
take a multipart `file` (JPEG, PNG or WebP, at most 10 MB and 40 megapixels).
The API re-encodes it as JPEG, which drops metadata such as GPS location,
at most 1600 px plus a 400 px `-thumb.jpg`, under a content-hash key, and
returns the references. Products and profiles store only references; new
data URLs are refused (`inline_image_not_allowed`), while an inline value a
record already holds may be resent until the startup backfill moves it.

Storage is a port with two adapters: S3-compatible (AWS S3, Cloudflare R2,
MinIO; required in production with an HTTPS `MEDIA_PUBLIC_BASE_URL`) and local
disk for development, served by the API at `/media/` with immutable caching
and no folder listings. Local references are API-relative, so Flutter and the
Angular dashboard resolve them against the API origin they use; small image
slots load the thumbnail. A startup backfill (`MEDIA_BACKFILL`) moves existing
data URLs from products, users, carts, orders and checkout receipts, replacing
each copy atomically; undecodable values are left in place and logged.
Registration no longer carries a photo: Flutter uploads it right after the new
session exists and keeps the account if that upload fails.

| Area | Result and scope |
| --- | --- |
| Go | Processor (resize, transparency, EXIF/GPS removal, unsupported data, decompression-bomb header), local store (paths, traversal), upload/profile/backfill usecases, inline checks for products, profiles and registration, production config |
| MongoDB integration | Full suite passed, including upload, serving headers, folder 404, size/type/role refusals, product references, inline refusal, profile photo, and the backfill across all five collections (idempotent) |
| S3 | Upload stored as JPEG objects in an `adobe/s3mock:4.10.0` bucket (MinIO images are no longer published) |
| Docker | Image builds; the non-root API creates `/app/data/media` and starts healthy |
| Flutter / Angular | `dart analyze` clean; Flutter tests plus journey; media URL resolution, multipart upload, registration photo upload and failure; Angular architecture, types and 55 tests |

Not verified: a real AWS/R2 bucket, a CDN, native Android photo picking, and
orphaned uploads (a photo picked but never saved stays stored; no cleanup job).

### Shop shipping fees — 2026-12-01

Each shop can set, on its storefront profile, `shipping_fee_satang` (charged
once per order from that shop, up to 1,000 baht) and
`free_shipping_min_satang` (orders whose merchandise subtotal before
discounts reaches it ship free). Both default to 0, so shops that set nothing
keep shipping free and existing totals are unchanged. Checkout adds the fee
to each seller order after coupons (coupons never discount shipping), stores
it in `shipping_cost_satang`, and includes it in the payment amount; refunds of
the order total therefore include it. `POST /cart/shipping-quote` quotes the
charges per shop for the selected lines, and Flutter shows them as the
checkout Shipping line (Calculating…, Free or the amount) and on order details;
the storefront editor has the two fields. A failure to read shop rates fails
the checkout instead of guessing a fee.

| Area | Result and scope |
| --- | --- |
| Go | Fee rule, two-shop checkout (fee, free shop, payment total), threshold, rate read failure, quote grouping and refusals, profile bounds |
| MongoDB integration | Full suite passed, including rate update and bounds, quote, a charged and paid order, and a free order over the threshold |
| OpenAPI | YAML parsed and every `$ref` resolved |
| Flutter | `dart analyze` clean; quote key, parsing, checkout total and Free shipping widget tests |

Not verified natively on Android; the Thai copy of the new labels was not
checked at 200% text on a device.

### Seller delivery details and the customer order timeline — 2026-12-01

Seller order cards now show who to ship to (recipient, phone and the address
snapshot) with a button that copies them for a shipping label. Orders record
`paid_at`, `processing_at`, `cancelled_at` and `refunded_at` alongside the
existing `shipped_at`/`delivered_at`, and the customer's order details show a
timeline: placed → payment confirmed → preparing → shipped (with carrier,
tracking number and a copy button) → delivered, or placed → cancelled, with a
refund appended to the stages reached. Orders placed before these times were
recorded still show the stages they reached, without times.

Writing the timeline exposed a bug in the unpaid-order card: the cancel dialog
read the checkout's order count from a provider only another card loaded, so
the "all orders of this checkout" warning could disappear; the card now
watches it.

| Area | Result and scope |
| --- | --- |
| MongoDB integration | Full app suite passed, including paid → processing → shipped → delivered times in order, the seller's recipient snapshot, and cancelled_at without paid_at |
| Flutter | `dart analyze` clean; timeline stages (unpaid, shipped, legacy, cancelled, refunded), tracking copy and recipient copy widget tests; full suite and journey |

Push notifications for status changes were not added; order screens still
poll.

### Flutter copy in ARB files — 2026-12-01

The remaining inline `tr(ref, en, th)` copy (198 call sites) moved to the
English and Thai ARB files and is read through `context.l10n`; the `tr` helper
is gone. Both files hold the same 427 messages (170 before), and
`test/l10n_parity_test.dart` fails when a message exists in one language only
or carries a leftover Dart escape. `dart analyze` clean; full Flutter suite and
journey passed. The Thai wording of the moved messages was carried over, not
reviewed by a native speaker.

### Flutter gate debt and typed routes — 2026-12-01

The building-flutter-apps gate findings named in the backlog were cleared:
private widget classes (37) are public (`@visibleForTesting` where
file-internal), bare `mounted` checks (12) use `context.mounted`, hard-coded
copy moved to ARB, and every page is now a typed `go_router_builder` route. The
remaining sixteen `GoRoute(path: '/…')` entries became route classes beside the
marketplace routes, with the same paths and query names (`/checkout?productId=…`
and `cartLineIds=…`), so links and tests keep working. Screens navigate with
`SomeRoute(...).go/push(context)`; the back button opens a typed route when
there is nothing to pop, and it pops the local, then the root navigator before falling back. No
location-string navigation is left: `continueAfterSignIn` opens
`SplashRoute(next: …)`, whose redirect validates `next` and applies the admin
rule. The redirect itself is a pure function, `resolveRedirect` in
`core/router/redirect_policy.dart`, checked by a role × page matrix test
(`test/redirect_policy_test.dart`), and tapped push notifications open from
`PushTargetListener` inside the signed-in shell instead of the root
navigator's context. Inline currency formatting uses
`num.asCurrency(locale)`, and the login form no longer uses a shrink-wrapped
`ListView`.

The rest of the gate debt was then cleared too; the gate reports 0 findings
over every hand-written file in `frontend/lib` (checked with both `/` and `\`
paths, since the editor hook passes Windows paths):

- **SnackBars (49).** Widgets no longer call `ScaffoldMessenger.of`. They use
  `appMessengerProvider` (`core/feedback/app_messenger.dart`): `show(context, …)`,
  or `of(context)` captured before an `await` for `show`/`clear`.
- **Prop drilling (39).** Widgets take plain values, callbacks, controllers or
  child widgets instead of entities. Examples: `ProductCard`, `CartItemCard`,
  `CheckoutLineTile`, `SupportTicketCard` (with `SupportMessageBubble`
  children), `ShopVoucherCard` and `CatalogPagination` take fields;
  `CartShopSection`, `CheckoutProductSection`, `SellerProductRail` and
  `SellerVoucherSection` take the child widgets their parent builds;
  `SellerAnalyticsTab`, `SellerStorefrontContent` and `SellerProfileHeader`
  watch their provider themselves; `SellerVariantEditor` takes the draft's six
  `TextEditingController`s; checkout coupons take an `onApply(seller, platform)`
  callback and the cart lines are recomputed from `cartProvider` when the order
  is placed. `AppBackButton` takes an `onNothingToPop` callback (home by
  default) and `AppProductImage` always covers its box (no caller passed `fit`).
- **Build helper.** `ProductDetailScreen._buildProduct` became
  `ProductDetailBody`, with a stateful `ProductImageGallery` owning the photo
  page; the screen keeps the option and quantity choice.
- **Storage (6).** `core/storage/session_token_datasource.dart`
  (`SessionTokenDatasource`, `StorageKeys`) is the only secure-storage user;
  the auth notifier and the Dio interceptor go through it.
  `core/storage/app_settings_local_datasource.dart` holds the
  SharedPreferences settings repository; `app_settings.dart` re-exports it and
  the state/interface moved to `app_settings_repository.dart`.

| Area | Result and scope |
| --- | --- |
| Flutter | `dart analyze` clean; 287 tests (typed route locations included) and the deterministic journey |
| Backend / Angular (unchanged by this) | gofmt, vet, unit tests and golangci-lint (0 issues); Angular architecture, types, 55 tests and build |

Native Android was rerun on this state with `scripts/test-real-backend-android.sh`
against the disposable fixture, on a cold-booted API 36 emulator: English auth
passed, and the Thai shopping journey at font scale 2.0 passed (registration
with policy consent and native keyboard, cart update, stock rejection with no
order, one paid order at the exact total, history, login/logout). Font scale
and IME settings were restored (1.0 / 0); the fixture and the emulator were
removed. Checkout still ran with the mock payment provider only.

### Backend lint, list paging and per-account auth limits — 2026-12-01

**Lint.** `backend/.golangci.yml` is a golangci-lint v2 config. The workflow
uses `golangci-lint-action@v8` with v2.15.0, whose release is built with a Go
that reads go 1.26 modules (the v1 binary failed on them). Locally v2.15.0
reports 0 issues (six findings were fixed: two ineffective assignments, a
redundant selector and three unused functions or variables), so the job is now
blocking. Its first remote run, at `562dfb8`, passed with 0 issues
(`actions/runs/46593171433`).

**Paging.** Eight lists that returned every record now return one page:
`GET /orders`, `/seller/orders`, `/seller/products`, `/support/tickets`,
`/refund-requests`, `/admin/users`, `/admin/products` and `/admin/orders`.
They take optional `page` and `limit` (default and maximum 100), sort newest
first with `_id` as a tie-breaker, and keep `data` as the array clients already
read, adding `meta` (page, limit, total, total_pages, has_next, has_previous)
beside it. Exports, account deletion and statistics still read every record
through the unpaged repository methods.

**Per-account limit.** Sign-in, registration, password reset and email
verification are limited per email (lower-cased) or, on the signed-in
verification endpoints, per user, across all client IPs, on top of the per-IP
limit: 10 at once, then 20 per hour (`AUTH_ACCOUNT_RATE_LIMIT_BURST`,
`AUTH_ACCOUNT_RATE_LIMIT_PER_HOUR`; 0 disables). Over the limit the API answers
429 `rate_limited` with `Retry-After`, the same way whether or not the account
exists, so `POST /auth/password/forgot` still reveals nothing.

| Area | Result and scope |
| --- | --- |
| Go | Page clamping and meta; per-account keying (normalized email, signed-in user, no key), body restored for the handler, Retry-After, slow buckets kept until refilled; `go vet`, gofmt, golangci-lint v2.15.0 0 issues |
| MongoDB integration | Full suite passed, including two-page seller products without repeats, capped limit, every paged endpoint's `meta`, and a 429 on login then forgot-password for the same email in different letter case |
| OpenAPI | `ListPage`/`ListLimit` parameters and `AccountRateLimited` response; YAML parsed and all 394 `$ref`s resolved |

**Client paging (added after).** Both clients now read `meta`:

- Flutter requests 20 records a page (`ApiConstants.listPageSize`) on all eight
  lists. Repositories return a `PagedList<T>` (`core/paging/paged_list.dart`,
  parsed by `apiPagedList`). The providers are notifiers with the
  `PagedListNotifier` mixin, so each list ends in an `AppLoadMoreFooter` with
  Load more, a spinner, and Try again after a failed page; the items already
  loaded stay. Repeats across pages are dropped by id, and a page that arrives
  after a refresh is discarded. The background refreshes of active orders and
  processing refunds re-fetch every loaded page instead of dropping back to
  page 1. Pull to refresh and mutations still start again from page 1. The
  admin search box at first filtered only the loaded pages; it now searches
  on the server (see below).
- Angular's admin users and products tabs page 50 at a time with Previous/Next
  (`loadUsers`, `loadProducts`), like the orders tab. The users and products
  KPI totals come from `meta.total`; the active and low-stock counts beside
  them now say "on this page".
- A response without `meta` (an older API) is read as one complete page.

| Area | Result and scope |
| --- | --- |
| Flutter | `dart analyze` clean, gate 0 findings, 296 tests (meta parsing, de-duplication, load more, failed page and retry, a late page after a refresh, reloading the loaded pages, the orders screen's Load more) and the journey |
| Angular | architecture, types, 57 tests (page/limit params, meta-based totals, `loadUsers`/`loadProducts` success and failure), build and mocked Playwright e2e |
| Native Android | English auth and Thai shopping at font scale 2.0 against the disposable real API, cold-booted API 36 emulator; order history now reads the paged endpoint |

No list in the fixture had more than one page at first; since 2026-12-02 the
native Android journey loads page 2 of its order history from the real API.

**Shared limits through Redis (added after).** With `RATE_LIMIT_REDIS_URL` set,
the per-IP and per-account limiters draw from token buckets in Redis
(`internal/adapter/redisratelimit`), so every API instance shares one bucket
per client and per account and adding instances does not multiply the limit.
Without it the buckets stay in memory per instance, as before.

- A Lua script refills and takes a token atomically, using Redis `TIME` so
  instance clocks do not matter. Keys are `ratelimit:` plus a SHA-256 hash of
  the limiter name and IP or email, so Redis holds no addresses or emails, and
  each key expires once a full refill would have topped it up.
- A Redis call gets 150 ms. On an error or timeout the request is checked
  against the instance's own buckets instead and a warning is logged at most
  once a minute, so an outage degrades to per-instance limits rather than
  failing or waving traffic through. A malformed URL stops startup; an
  unreachable server at startup is only logged. The client closes on shutdown.

| Area | Result and scope |
| --- | --- |
| Go unit | Shared store decides, namespacing by limiter, fallback on errors, nil store stays local, per-account middleware through the shared store; key hashing, TTL, bad URL, unreachable server |
| Redis integration (`redis:8.12-alpine`) | Burst, refill, separate clients, TTL, no IPs in keys; two clients share one bucket |
| App integration | Two API instances on one database and Redis: one wrong login on each spends the shared burst, then both answer 429; with Redis unreachable the API starts and limits per instance |
| Checks | gofmt, vet, unit and full integration suites, `go test -race` for the HTTP, Redis and app packages in `golang:1.26.11`, golangci-lint 0 issues, govulncheck nothing reachable |

The integration Compose file, `scripts/test-integration.ps1` and the CI
integration step now start Redis on port 16380 (`RATE_LIMIT_TEST_REDIS_URL`).
A managed or clustered Redis in a real deployment has not been tried.

**Server-side admin search (added after).** Paging had left the admin search
box filtering only the pages already loaded, so a match on a later page was
never found. `GET /admin/users`, `/admin/products` and `/admin/orders` now
take an optional `search` (at most 100 characters, else 400
`validation_error`), applied before paging so `meta.total` counts matches:

- Each whitespace-separated term (up to 5, repeats dropped) must appear in one
  of the list's fields: users in name, last name, email or role; products in
  name, shop name or category; orders in customer name, shop name or status.
  A term that is a whole record ID also matches that record.
- Matching is case-insensitive and literal: terms are escaped with
  `regexp.QuoteMeta`, so input is never a regular expression. The unanchored
  patterns cannot use an index; that is accepted for paged, admin-only lists.
- Flutter keeps the search in `adminSearchProvider`; the three admin list
  providers watch it, so a new search reloads each from page 1 and Load more
  keeps it. The field applies it 350 ms after typing stops and limits input
  to 100 characters.
- Angular's store applies it 350 ms after typing stops (or on Enter) to the
  users and products tabs, cancelling a request still in flight; Previous/Next
  keep it. While a search is applied the users and products KPIs keep their
  last full totals. The users status filter (all, active, banned, admin) at
  first applied only to the loaded page; it is now sent as `status` too.

**Server-side user status (added after).** `GET /admin/users` takes `status`:
`active` (not banned), `banned`, or `admin` (has the admin role); `all` or
empty lists every account. Anything else is a 400 `validation_error`. It is
combined with `search` before paging (`model.UserListFilter`), so `meta.total`
counts the matches. The Angular store reloads users from page 1 when the
filter changes and keeps it for Previous/Next; while it is set, the users KPI
keeps its last full total. Verified by Go unit tests (status parsing), a
MongoDB integration test (a ban counted beyond the first page, active excludes
it, admins only, status with search, an unknown status refused), the full
integration suite, golangci-lint (0 issues), and 61 Angular tests with build
and e2e.

| Area | Result and scope |
| --- | --- |
| Go | Search terms split, de-duplicated and capped; gofmt, vet, unit tests, golangci-lint 0 issues |
| MongoDB integration | Full suite passed; a match on page 2 counted in `meta.total`, multi-term AND, field and category terms, `.*` matched literally, ID search on products and orders, email in other letter case, role, customer name, blank search, 101 characters refused |
| Flutter | `dart analyze` clean, gate 0 findings on the changed files, 299 tests (query parameter, providers reload from page 1 and keep the search for Load more, no reload for an unchanged search, debounce and clear in the screen) |
| Angular | architecture, types, 59 tests (search parameter, debounce, Previous/Next keep the search, KPIs keep totals), build and mocked Playwright e2e |
| OpenAPI | `AdminListSearch` parameter on the three admin lists |

Native Android was not rerun: the change is admin-only and the native harness
covers customer auth and shopping.

### Native checkout extensions — 2026-12-02

The Thai Android journey at font scale 2.0 now also covers:

- adding an address from checkout and choosing it over the default;
- a 40-baht shop shipping fee in the quote and the paid total;
- pay-again and cancel of unpaid orders, with the cancelled unit returned to
  stock.

It found two checkout bugs, both now fixed. A chosen address was lost once its
card scrolled out of the lazy list, so the order went to the default address;
the screen now keeps the choice. The needs-review summary overflowed at 200%
text. Results: `dart analyze` clean, gate 0 findings on the changed files,
300 Flutter tests including a regression test for the lost address, the
deterministic journey, and the native run on API 36. Details are in the
[Android verification record](android-shopping-verification.md).

### Marketplace growth, receipts, moderation parity and native journey — 2026-12-02 to 2026-12-07

Subsequent commits through `b2f9804` (`origin/main` on 2026-12-07) delivered and
verified:

- **Native Android journey expansions (2026-12-02):** Emailed verification and
  password-reset codes over SMTP to a `mailpit` fixture service (`96dd34d`),
  profile photo upload and account deletion (`74ce061`), and page-2 `Load more`
  against the real API (`0b8a613`). CI moved Android E2E rendering to Skia
  (`E2E_NO_IMPELLER=true`, `295e17d`) because Impeller crashed `qemu` under
  SwiftShader on GPU-less runners.
- **Visual polish, accessibility, demo catalog and screenshot catalogue:**
  Brand gradients, danger styling, system dark mode on Angular (`91aae07`),
  accessibility checks on both clients (`d556d27`), Flutter admin user-status
  chips (`fb4da3b`), UI detail batch (ICU plurals, skeletons, `Hero` images,
  shared line/total/status widgets, `f7d9cab`), opt-in `SEED_DEMO_CATALOG`
  through use cases (`6b24d10`), and one-command UI screenshot catalogue
  `npm run screens` (`15d9c50`).
- **Back-in-stock alerts (`974a6a9`, `18f06ef`, `b037efe`):** Per-product
  subscriptions on sold-out items (409 `product_in_stock`), migration v19,
  `RestockAlertWorker`, seller restock-demand endpoint and Angular seller card,
  personal-data export v2 and account erasure.
- **Product Q&A (`2561fe6`, `36b9f25`, `bc68ca1`):** Public questions on
  products (10–500 chars, max 3 open per customer/product, not own product),
  seller unanswered-first inbox and answer editor, audited admin moderation,
  migration v20, export v3 and anonymized retention on erasure.
- **PDF order receipts (`4aa6772`, `75ebd43`):** Owner-only `GET /orders/{id}/receipt?lang=en|th`
  for paid/refunded orders (`Cache-Control: private, no-store`), shaped with
  `go-text/typesetting` (HarfBuzz glyph positioning for stacked Thai marks) and
  the embedded OFL Prompt font ("not a tax invoice").
- **Flash sales and 7-tab Flutter admin (`7ba8a63`..`b2f9804`):** Time-windowed
  percentage sales with unit caps and per-customer allowances (migration v21,
  transactional claim/redeem/release through `FlashSaleProducts`), Flutter
  shopper/seller UI, Angular admin flash-sales panel, and Flutter admin
  moderation tabs for support, refunds, questions and flash sales.
- **Verification on `b2f9804` (2026-12-07):** `dart analyze` clean and **358
  Flutter tests** passed; English auth and the Thai native Android API 36
  journey at font scale 2.0 passed end to end including flash sales,
  back-in-stock notifications, product Q&A and PDF receipt download. Angular
  passes architecture (35 files), types, tools (4 tests), **70 unit tests** in
  17 files (statements 91.89%, branches 94.24%, functions 86.66%, lines 91.95%)
  and production build.

### Device push notifications and preferences — 2026-12-07

Customers can register devices for push notifications and toggle four push
categories (`orders`, `stock_alerts`, `questions`, `shops`) while the in-app
inbox continues receiving every notification:

- **Backend (`backend/`):** Migration v22 (`push_notifications`), `push_tokens`
  (upserted by token so signing into another account on the same device moves
  ownership), `notification_preferences`, `PUT`/`DELETE /users/me/push-tokens`,
  `GET`/`PUT /users/me/notification-preferences`, leased `PushDelivery` /
  `PushWorker` with 1-hour stale-push cutoff and rejected-token pruning, `fcm`
  HTTP v1 (OAuth2 service account) and `log` adapters (`PUSH_PROVIDER=none|log|fcm`;
  `log` rejected in production), personal-data export format v4 (`push_devices`
  without raw tokens, plus `push_preferences`), account erasure cleanup,
  OpenAPI contract, and `.env` templates.
- **Frontend (`frontend/`):** `firebase_messaging`, opt-in `PUSH_ENABLED`
  behind `FirebaseConfig.pushActive`, `PushGateway` / `PushSetup`, `PushLifecycle`
  and `PushBootstrap` (permission, token register/refresh, logout removal,
  foreground snackbar with inbox refresh, typed route navigation via
  `PushTarget`), `PushPreferencesCard` toggled inside `NotificationsScreen`,
  and EN/TH ARB strings.

| Area | Result and scope |
| --- | --- |
| Go | `go test ./...` (including `push_usecase_test.go`, `fcm_test.go` against `httptest`, `config_test.go`), `go vet` (default and `integration` tags), `go build ./...`, `golangci-lint run ./...` (0 issues) |
| MongoDB / S3 / Redis integration | Full tagged suite passed (`TestPushTokensPreferencesWorkerExportAndErasure` plus all existing integration tests) |
| Flutter | Package-root `dart analyze` clean (0 issues with `riverpod_lint` + `flutter_skill_lints`), **364 unit/widget/responsive/l10n/architecture tests** passed (including 6 new tests in `test/push_feature_test.dart` covering 320 px Thai at 200% text), plus the deterministic customer journey |
| Angular | `check:architecture` (35 files), `check:types`, `test:tools` (4/4), 70 unit tests (17 files) and production build passed |

Not verified: live FCM delivery through Google's FCM servers on a physical
Android/iOS device (the FCM adapter is verified against an in-process HTTP test
server and the worker against the `log` provider in MongoDB integration).

### Marketplace hardening, chat, returns and tooling — 2026-12-10 to 2026-12-11

Committed per section and pushed to `origin/main` through `70a4647` on
2026-12-11 (see `git log` for the sections):

- **Backend:** per-account abuse limits shared through Redis; Thai substring
  search; admin access management (`admin_manager` only); outbox dead
  letters and reservation reconciliation; a k6 load test; customer-shop chat
  with unread badges, blocking, reported messages and live updates over
  Server-Sent Events (`GET /conversations/{id}/events`, shared across
  instances through Redis, migration v27); push to Firebase Installation
  IDs (`kind: fid`, sent as `message.fid`); relevance ranking with typo
  correction (`corrected_query`); whole-order returns and exchanges that end
  in the normal refund request (migration v28, export format 10).
- **Frontend:** five-tab navigation, since 2026-12-16 a floating gradient
  bar with a sliding selected circle that hides on scroll (native Android
  run pending); Flutter 3.50.2 / Dart 3.14.2 with
  `material_ui` imports, AGP 9.3.1, Gradle 9.5.0 and built-in Kotlin; a
  `dart format` CI check (tall style); the shop's side of chat; report and
  block in chat; screen-reader labels, 48 dp targets and contrast checked on
  every native journey screen; live chat; "Most relevant" as the default
  sort with a spelling note; customer and shop returns screens;
  `flutter_skill_lints` 0.16.0 adopted in stages (the rules that still fail
  are listed with counts under `diagnostics:` in
  [analysis_options.yaml](../frontend/analysis_options.yaml)).
- **Dashboard:** chat message reports in the moderation queue; dependency
  refresh.
- **Toolchain:** Go 1.26.12 after govulncheck reported five standard-library
  issues fixed there (`fb89a74`, local).

| Area | Result and scope |
| --- | --- |
| Go | `go test`, `go vet`, `go build`, golangci-lint (0 issues) and govulncheck (no reachable vulnerabilities on go1.26.12) |
| MongoDB / S3 / Redis integration | Full disposable suite, including two API instances sharing chat events and rate limits through one Redis, ranked Thai/English search and the returns flow |
| Flutter | `dart analyze` clean with `riverpod_lint` and `flutter_skill_lints`, the format check, **439 tests** plus the deterministic journey |
| Android real backend | API 36 emulator (`-gpu host`): English auth and the Thai journey at 200% text, including shop chat with a live reply (about 270-280 ms) and the screen-reader audit, after each section |
| Angular | Architecture, types, unit tests, build and e2e passed locally; CI passed at `70a4647` |
| Remote CI at `70a4647` | Frontend (including the API 35 Android journey) and dashboard passed; backend tests and lint passed but govulncheck failed (fixed locally by `fb89a74`, not yet pushed) |

Not verified: real push delivery on a device (no Firebase project is
configured), Thai word segmentation and Thai typo correction (not
implemented). Later the same day admins got a returns list
(`GET /admin/returns`, Angular Operations) and shops a one-time restock of
received refund returns (migrations v29 and v30), both covered by the
unit and MongoDB integration suites and the client tests. Partial returns
(chosen lines and units, refunds of their share, partial seller ledger
reversals) followed, with an integration test from checkout to the seller
balance and stock; a security review
([record](security-review-2026-12-11.md)) added stream, report, return
and push-registration limits; and a two-instance chat load test delivered
3,000 replies to 1,000 open streams (p95 58 ms).

### Responsive UI verification

The UI pass improves color contrast, touch targets, desktop product layout,
mobile admin navigation, persistent search/filter labels, and form/checkout
layouts. Flutter admin and seller headers can scroll when keyboard insets or
large text leave little vertical space; status chips no longer compete with
order details in a fixed ListTile row.

Regression coverage includes 24 product/cart/catalog viewport cases, a contrast
check, and 84 cases covering login, registration, checkout, order history/detail, profile/edit, seller
application/product/storefront/dashboard, and Flutter admin. The latter cases
visit dashboard tabs and scroll form content. Scenarios include widths 320,
390, 768, 840 and 1440, short landscape viewports, English/Thai, up to 200% text,
dark mode and simulated keyboard insets. Angular checks cover widths 320, 390,
768, 1024 and 1440 with navigation visibility and page overflow assertions.

The subsequent [Android shopping verification](android-shopping-verification.md)
also exercised native font scaling and keyboard insets against the real API,
and fixed catalog pagination, order/reservation layouts, stock-error messaging,
retry notifications and mobile drawer dismissal. Its test includes independent
API checks of totals, stock, cart contents and paid orders.

These checks establish the tested scenarios, not a guarantee for every possible
content length, device keyboard, or native platform. Payment provider behavior
and native release verification remain separate work.

For client real-backend tests, start the shared fixture from the repository root:

~~~powershell
docker compose -p ecommerce-e2e -f testdata/docker-compose.e2e.yml up -d --build --wait
~~~

Then from `web_dashboard/`:

~~~powershell
$env:E2E_REAL_BACKEND = '1'
$env:PLAYWRIGHT_API_BASE_URL = 'http://127.0.0.1:18080/api/v1'
npm run e2e:real
~~~

From `frontend/`, with an Android emulator already booted:

~~~powershell
flutter test -d emulator-5554 integration_test/real_backend_auth_test.dart --dart-define=API_BASE_URL=http://10.0.2.2:18080/api/v1 --reporter expanded
~~~

This command checks authentication only. For the complete shopping journey,
native font/keyboard settings, the `E2E_DISPOSABLE` guard and host screenshot
driver, use [the Android verification record](android-shopping-verification.md).
The device ID must match the running emulator. The updated Android CI definition
runs English auth followed by Thai shopping at native font scale 2.0 on API 35.
It uses `frontend/scripts/test-real-backend-android.sh`, restores device settings
on exit and uploads `android-shopping-evidence` (test logs, logcat, backend logs,
screenshots and driver result when available). The API 36 results above remain
local evidence; no remote workflow run has been performed for this change.
Finally, from the repository root:

~~~powershell
docker compose -p ecommerce-e2e -f testdata/docker-compose.e2e.yml down --volumes
~~~

This cleanup command is for the disposable test project; do not apply it to the
normal persistent development database. The test services and emulator created
for the validation were stopped afterward.

### Windows Java build issue recorded during earlier validation

Java selector creation failed with `Unable to establish loopback connection` /
`UnixDomainSockets.connect0: Invalid argument` when using the Windows temporary
directory. A standalone Java probe reproduced it independently of the app.

Using a socket directory under the repository's Git directory made the probe and
Gradle startup succeed. For this environment, apply the override to the current
PowerShell test process only, from the repository root:

~~~powershell
$socketDir = Join-Path (Get-Location) '.git/java-sockets'
New-Item -ItemType Directory -Path $socketDir -Force | Out-Null
$env:JAVA_TOOL_OPTIONS = ($env:JAVA_TOOL_OPTIONS + " -Djdk.net.unixdomain.tmpdir=$socketDir").Trim()
~~~

This example assumes the current checkout's `.git` is a directory; linked worktrees
must resolve a writable Git directory first. Remove the added option after testing
or close the shell. No global Java/Flutter setting was changed.

A separate cached Flutter Gradle plugin JAR was only 924 bytes and lacked its
declared implementation class. Running `gradlew.bat help --no-daemon --rerun-tasks`
from `frontend/android/` rebuilt the SDK plugin cache and succeeded.
Gradle installed the missing pinned NDK during configuration.
No application source change was required to pass the device test.

### Remaining verification and release work

- External Stripe payment/refund tests skipped because `STRIPE_TEST_SECRET_KEY`
  was not configured. Local mock/webhook contracts do not prove external Stripe execution.
- The emulator shopping journey used mock payment. Physical-device purchases
  and a complete external-provider payment-to-refund journey remain unverified.
- iOS (on hold): `.github/workflows/ios.yml` compiles an unsigned release build on
  a Mac runner when started by hand; no run has finished yet. The app was never started on an
  iPhone or simulator, and signing, push capability and App Store delivery need
  an Apple developer account.
- Signed Android releases, production deep-link associations, activated
  Firebase reporting, and production deployment were not verified.
- Monitoring configuration exists; live metrics/alerts/traces were not audited.
- govulncheck runs locally and in CI (clean on go1.26.12); the backend
  race/coverage CI variant is still CI-only.
- On 2026-12-10 the Android build moved to AGP 9.3.1, Gradle 9.5.0 and
  built-in Kotlin (no Kotlin Gradle Plugin), which cleared the remaining
  Kotlin Gradle Plugin warnings recorded on 2026-12-06.
- Remote GitHub Actions workflows have passed at earlier pushed checkpoints
  (including `8f43aae`, `562dfb8`, `125ca9c` and `706502f`; see
  [the Android verification record](android-shopping-verification.md) and
  `AGENTS.md`), using Skia (`E2E_NO_IMPELLER=true`) for the GPU-less runner's
  API 35 Android journey while local hardware-accelerated API 36 runs verify
  Impeller. Real SMTP provider delivery (beyond the Mailpit E2E container) and
  live FCM push delivery on a physical device remain unverified.

## Commit organization and evidence

The seven local implementation commits and subsequent UI/documentation commits are recorded in
[the commit plan](local-change-commit-plan.md).
Their manifests are a historical snapshot, not a current dirty-file count.

Owning sources for this guide: `backend/internal/app/application.go`,
`backend/internal/app/app.go`, domain ports/models, HTTP error helpers,
[backend architecture](../backend/docs/architecture.md),
[Flutter architecture](../frontend/docs/flutter_architecture.md),
[Angular architecture](../web_dashboard/docs/architecture.md),
the three dependency manifests and Flutter lockfile, Compose fixtures,
the workflow files, and the integration tests. The verification results above
are retained from the earlier local validation record, with skipped checks
stated explicitly. They were not rerun as part of the source/documentation
review. Source inspection establishes implementation presence; it does not
establish a new end-to-end test result.
