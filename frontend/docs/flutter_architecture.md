# Flutter architecture

The Flutter application uses feature-first Clean Architecture. Each feature owns
its data, domain, and presentation code instead of sharing feature internals
through global folders.

Source/status review: **2026-12-07**. The application serves customer shopping,
approved-seller management and 7-tab Flutter admin workflows in English and Thai.
See [the project guide](../../docs/project-overview.md) for the cross-stack map.

```text
lib/
├── core/                         # Cross-cutting platform and application code
├── l10n/                         # EN/TH ARB and generated localization code
└── features/
    └── <feature>/
        ├── data/
        │   └── repositories/     # API-backed contract implementations
        ├── domain/
        │   ├── entities/         # Business data and value types
        │   ├── repositories/     # Framework-independent contracts
        │   └── usecases/         # Reusable business operations
        └── presentation/
            ├── providers/        # Riverpod state and dependency composition
            ├── screens/          # Routed pages
            └── widgets/          # Feature-owned reusable UI
```

The `privacy` feature owns consents, the policy screen and the personal-data
export; it shares the export through `core/share/file_share.dart`, whose
gateway provider tests replace with a fake (reused by `order` for PDF receipt
downloads). The `order` feature owns pay-again and cancel for unpaid orders
(`UnpaidOrderActions`); it reuses the checkout feature's payment presenter and
the cart repository's mock confirmation. The `flash_sale` feature owns active
shopper rails, product sale banners and seller flash-sale management; `admin` exposes seven moderation tabs (users, products, orders, support, refunds,
questions and flash sales). The `push` feature (`core/push` and `features/push`)
owns opt-in FCM device-token registration/removal (`PushLifecycle` +
`PushBootstrap`), foreground notification banners, tapped push routing via
`PushTarget`, and per-category push preferences (`PushPreferencesCard` in
`NotificationsScreen`).

Features that contain only UI composition, such as `home` and `profile`, may
start with only a `presentation` layer. Add `domain` or `data` only when the
feature gains business rules or infrastructure of its own.

## Dependency rule

- `domain` is framework-independent and cannot import `data`, `presentation`,
  Flutter, Dio, GoRouter, or Riverpod.
- `data` may depend on domain contracts and entities, but cannot import
  presentation code.
- `presentation` may depend on domain contracts and receives implementations
  through generated Riverpod providers.
- Cross-feature access uses public domain types or provider APIs. A feature must
  not reach into another feature's data implementation.
- All providers use `riverpod_annotation` code generation. Manual legacy
  `Provider`, `FutureProvider`, and `NotifierProvider` declarations are not used.

The architecture test under `test/architecture` enforces the dependency rule
and prevents the former `model`, `provider`, `screen`, and `widget` folders from
returning at a feature root.

## Application composition and data flow

- `lib/main.dart` bootstraps opt-in telemetry and the production `ShopApp`.
  The app shell binds the router, theme, locale and localization delegates.
- `core/router/app_router.dart` owns session/role redirects only. Every page
  is a typed route class in `marketplace_routes.dart` (paths and query names
  live there); screens navigate with `SomeRoute(...).go/push(context)`. The
  validated post-sign-in `next` target is the one location string, opened by
  `continueAfterSignIn`.
- Annotated Riverpod providers compose repository implementations and feature
  state. Generated `.g.dart` files stay beside their declarations.
- Shared Dio infrastructure owns API configuration, authentication headers,
  refresh/retry and response envelopes. Access/refresh tokens live in secure
  storage behind `core/storage/session_token_datasource.dart`, the only file
  that imports the storage SDK; session changes invalidate account-scoped state.
- Theme/language preferences persist through the settings repository backed by
  SharedPreferences (`core/storage/app_settings_local_datasource.dart`).
- Paged API lists return `PagedList<T>` (`core/paging`); their providers mix
  in `PagedListNotifier` (first page on build, `loadMore`, reload of every
  loaded page) and screens end the list with `AppLoadMoreFooter`. A filter
  belongs on the server: admin lists watch `adminSearchProvider` and send it
  as `search`, so a new search reloads from page 1 instead of filtering pages.
- Widgets show messages through `appMessengerProvider`, never
  `ScaffoldMessenger.of`, and take plain values, callbacks, controllers or child
  widgets rather than entities; a child that needs more watches its provider. ARB/gen-l10n supports EN/TH; all UI copy comes from ARB
  (`context.l10n`); the paired `tr(ref, en, th)` helper was removed on 2026-12-01
  and a test keeps it out, along with EN/TH key parity.

Cart mutations refetch or reconcile server state. Checkout preserves idempotency
keys across retry, reserves stock on the API and obtains a payment session.
Stripe UI success does not determine order payment status. The development mock
flow explicitly confirms through the API; production rejects that provider.
Order/history providers query the server and poll active order state.

## Responsive UI behavior

Catalog/product/cart layouts adapt to available width and text scaling.
Catalog pagination text wraps between its navigation buttons. Registration and
checkout avoid competing fixed-width fields/actions. Admin/seller headers scroll
when little vertical space remains; tabs scroll horizontally. Order history,
seller names, amounts and reservation status content can wrap or stack.
Signed-in navigation is a five-tab bar (a rail on expanded windows); tab roots
have no back button and secondary pages open over the bar.

A stock rejection displays actionable EN/TH copy with the API trace reference.
Successful checkout retry clears previous notifications. These behaviors have
regression/native coverage; they are not a guarantee for all content/devices.

## Test structure and verification

| Path | Role |
| --- | --- |
| `test/` | Unit, provider, widget, architecture and deterministic app-journey tests |
| `test/helpers/responsive_fixtures.dart` | Shared layout fixtures and order repository stub |
| `integration_test/customer_journey_test.dart` | Customer journey using repository test doubles |
| `integration_test/real_backend_auth_test.dart` | Native login, authenticated profile and logout against the real API |
| `integration_test/real_backend_shopping_test.dart` | UI registration, cart, stock rejection/retry, mock payment and persisted history against the real API |
| `test_driver/shopping_driver.dart` | Host-side screenshot/result export for `flutter drive` |
| `lib/core/testing/app_widget_keys.dart` | Stable selectors shared by widgets and integration tests |

From `frontend/`:

~~~powershell
dart analyze
flutter test --exclude-tags integration
flutter test --tags integration --exclude-tags real-backend
~~~

The latest local `flutter test` run (**2026-12-07**) passed **364 tests** plus
the deterministic journey with clean package-root `dart analyze`.
Layout checks include 24 product/cart/catalog scenarios, 84 remaining-screen
scenarios, accessibility/contrast checks and localized stock errors. Native API
36 Android verification passed English auth and Thai shopping at Android font
scale 2.0 across registration, Mailpit SMTP codes, profile photo upload,
address-book checkout, shop shipping fee, stock rejection/retry, mock payment,
pay-again/cancel, `Load more`, flash sales, back-in-stock alerts, product Q&A,
PDF receipt download and account deletion.
See [the Android verification record](../../docs/android-shopping-verification.md)
for commands, actor/data isolation, screenshot limitations and cleanup.

The GitHub Actions definition uses package-root `dart analyze` and runs the
real-backend journeys on API 35 through `scripts/test-real-backend-android.sh`
(with `E2E_NO_IMPELLER=true` Skia rendering on GPU-less runners): English auth
at font scale 1.0, followed by Thai shopping at font scale 2.0 with native
keyboard enabled. The runner restores settings and stops the app on exit; the
workflow captures backend logs, removes its disposable fixture and uploads
test/device/backend logs plus available screenshots/results for seven days.
`bash scripts/test-real-backend-android.test.sh` checks runner success/failure
propagation and cleanup using command stubs before starting the fixture.

Remote CI workflows have passed at earlier pushed checkpoints (see `AGENTS.md`
and the verification record). External Stripe/refund execution, real SMTP/FCM
providers, physical devices, iOS, signed releases and production Firebase
activation remain separate verification work.
