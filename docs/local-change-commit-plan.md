# Local change commit plan

Current-status update, 2026-11-07: the later Docker-enabled backend integration
suite, Angular real-backend journey, and Android real-backend authentication
and full Thai shopping/mock-payment journey passed. Flutter now has 205 passing
tests and clean package-root `dart analyze`. Test services and the emulator were
cleaned up. The earlier Docker-unavailable statements below remain historical
execution notes.
External Stripe tests remained skipped. See [the current project guide](project-overview.md)
for the tooling workaround, verification boundaries, and release follow-ups.

Original snapshot: 2026-11-07, C:/projects/Fullstack_ecommerceApp. The user approved this sequence and it was implemented as seven local commits. The manifests below preserve the original planning snapshot; see the execution record at the end. No push or publication was performed.

The initial Git inventory contains 443 changed paths. Seven commit sections account for 439 paths; four generated artifacts are excluded. backend/.env is assigned only for a future index removal, never for staging its current content. Counts are paths reported by Git before rename detection, so a deleted old path and its untracked replacement are counted separately.

Grouping principle: preserve the existing source/test/generated-file dependency graph. The backend composition root, Flutter router, and Angular shell already connect the new features. These sections are conservative whole-file staging boundaries; intermediate commits have not been compiled or tested. Do not describe them as independently verified.

## Proposed sequence

| Order | Commit message | Snapshot paths |
| --- | --- | ---: |
| 1 | chore(config): add environment templates and stop tracking local secrets | 4 |
| 2 | feat(api): implement layered marketplace backend and payment workflows | 159 |
| 3 | feat(flutter): deliver layered marketplace client and customer journeys | 185 |
| 4 | feat(dashboard): build layered Angular admin and seller workflows | 77 |
| 5 | chore(ops): configure replica-set deployment and observability | 4 |
| 6 | ci: verify backend and clients with integration journeys | 4 |
| 7 | docs: document marketplace setup and production operations | 6 |

## Review and staging rules

- Review each section before staging; do not use blanket git add . or git add backend/.
- Stage deletions and replacement paths together; allow Git to detect renames after staging.
- Preserve source declarations and generated files together; do not regenerate dependencies merely to split commits.
- Inspect the staged diff and run the section validation before creating each commit. Stop on failures.
- Commit creation and remote operations remain separate actions requiring the user instruction.
- Git emitted a filename-too-long warning under ecommerce/frontend/build/. The 443 count is the current visible Git inventory, not proof that every filesystem artifact was traversed. Resolve that warning before any broad staging.

## Commit 1 - chore(config): add environment templates and stop tracking local secrets

Add the backend ignore rule and development/production environment examples. Review placeholder values before staging.

Special handling: backend/.env is currently tracked. The intended change is removal from the Git index while preserving the local file, not committing its current contents. No untracking has been performed by this planning task. Add ignore rules for the four excluded artifacts before broad backend staging.

Validation: confirm the environment templates contain placeholders only; confirm the local .env file still exists after any later untracking; inspect the staged diff for this commit.

Exact snapshot manifest (4 paths). Status: M modified, D deleted, ?? untracked.

~~~text
 M backend/.env
?? backend/.env.example
?? backend/.env.production.example
?? backend/.gitignore
~~~

## Commit 2 - feat(api): implement layered marketplace backend and payment workflows

Keep the old-path deletions together with replacement adapters, domain models, application use cases, platform code, composition root, module/lock files, Dockerfile, API contract, architecture checks, and backend tests. Includes checkout, payments/refunds, reservations/inventory, growth, seller profiles, and admin operations.

Dependency: commit 1. The composition root already constructs the new repositories and workflows; domain/ports.go and the OpenAPI contract span multiple features. This is a proposed atomic backend snapshot, not a proven behavior-preserving refactor. Smaller feature commits require reconstructing intermediate code and validating it.

Validation from backend/: go test ./...; go vet ./...; go build ./...; then scripts/test-integration.ps1 using the disposable MongoDB replica set. Race/coverage and vulnerability checks are defined in backend CI. Keep the new integration harness with this commit.

Exact snapshot manifest (159 paths). Status: M modified, D deleted, ?? untracked.

~~~text
 M backend/Dockerfile
 M backend/api/openapi.yaml
 D backend/cmd/main.go
 M backend/go.mod
 M backend/go.sum
 D backend/internal/config/config.go
 D backend/internal/config/config_test.go
 D backend/internal/db/migrate.go
 D backend/internal/db/migrate_test.go
 D backend/internal/db/mongo.go
 M backend/internal/domain/errors.go
 M backend/internal/domain/ports.go
 D backend/internal/handler/admin_handler.go
 D backend/internal/handler/auth_handler.go
 D backend/internal/handler/auth_handler_test.go
 D backend/internal/handler/cart_handler.go
 D backend/internal/handler/errors.go
 D backend/internal/handler/health_handler.go
 D backend/internal/handler/health_handler_test.go
 D backend/internal/handler/product_handler.go
 D backend/internal/handler/seller_handler.go
 D backend/internal/handler/user_handler.go
 D backend/internal/httpx/response.go
 D backend/internal/metrics/metrics.go
 D backend/internal/metrics/metrics_test.go
 D backend/internal/middleware/auth.go
 D backend/internal/middleware/auth_test.go
 D backend/internal/middleware/observability.go
 D backend/internal/middleware/observability_test.go
 D backend/internal/middleware/ratelimit.go
 D backend/internal/middleware/ratelimit_test.go
 D backend/internal/middleware/timeout.go
 D backend/internal/model/cart.go
 D backend/internal/model/order.go
 D backend/internal/model/product.go
 D backend/internal/model/refresh_token.go
 D backend/internal/model/user.go
 D backend/internal/observability/observability.go
 D backend/internal/repository/cart_repo.go
 D backend/internal/repository/order_repo.go
 D backend/internal/repository/product_repo.go
 D backend/internal/repository/refresh_token_repo.go
 D backend/internal/repository/user_repo.go
 D backend/internal/usecase/admin_usecase.go
 D backend/internal/usecase/auth_usecase.go
 D backend/internal/usecase/auth_usecase_test.go
 D backend/internal/usecase/cart_usecase.go
 D backend/internal/usecase/cart_usecase_test.go
 D backend/internal/usecase/product_usecase.go
 D backend/internal/usecase/seller_usecase.go
 D backend/internal/usecase/user_usecase.go
?? backend/cmd/api/main.go
?? backend/docs/architecture.md
?? backend/docs/integration-testing.md
?? backend/internal/adapter/http/handler/admin_handler.go
?? backend/internal/adapter/http/handler/auth_handler.go
?? backend/internal/adapter/http/handler/auth_handler_test.go
?? backend/internal/adapter/http/handler/cart_handler.go
?? backend/internal/adapter/http/handler/errors.go
?? backend/internal/adapter/http/handler/errors_test.go
?? backend/internal/adapter/http/handler/growth_handler.go
?? backend/internal/adapter/http/handler/health_handler.go
?? backend/internal/adapter/http/handler/health_handler_test.go
?? backend/internal/adapter/http/handler/marketplace_link_handler.go
?? backend/internal/adapter/http/handler/marketplace_link_handler_test.go
?? backend/internal/adapter/http/handler/order_handler.go
?? backend/internal/adapter/http/handler/payment_handler.go
?? backend/internal/adapter/http/handler/product_handler.go
?? backend/internal/adapter/http/handler/seller_handler.go
?? backend/internal/adapter/http/handler/seller_profile_handler.go
?? backend/internal/adapter/http/handler/user_handler.go
?? backend/internal/adapter/http/httpx/response.go
?? backend/internal/adapter/http/middleware/auth.go
?? backend/internal/adapter/http/middleware/auth_test.go
?? backend/internal/adapter/http/middleware/observability.go
?? backend/internal/adapter/http/middleware/observability_test.go
?? backend/internal/adapter/http/middleware/ratelimit.go
?? backend/internal/adapter/http/middleware/ratelimit_test.go
?? backend/internal/adapter/http/middleware/timeout.go
?? backend/internal/adapter/mongodb/db/documents.go
?? backend/internal/adapter/mongodb/db/documents_test.go
?? backend/internal/adapter/mongodb/db/id_codec.go
?? backend/internal/adapter/mongodb/db/migrate.go
?? backend/internal/adapter/mongodb/db/migrate_test.go
?? backend/internal/adapter/mongodb/db/mongo.go
?? backend/internal/adapter/mongodb/repository/admin_operations_repo.go
?? backend/internal/adapter/mongodb/repository/cart_repo.go
?? backend/internal/adapter/mongodb/repository/checkout_request_repo.go
?? backend/internal/adapter/mongodb/repository/coupon_repo.go
?? backend/internal/adapter/mongodb/repository/engagement_repo.go
?? backend/internal/adapter/mongodb/repository/inventory_movement_repo.go
?? backend/internal/adapter/mongodb/repository/notification_outbox_repo.go
?? backend/internal/adapter/mongodb/repository/notification_repo.go
?? backend/internal/adapter/mongodb/repository/order_repo.go
?? backend/internal/adapter/mongodb/repository/order_repo_test.go
?? backend/internal/adapter/mongodb/repository/payment_webhook_event_repo.go
?? backend/internal/adapter/mongodb/repository/product_repo.go
?? backend/internal/adapter/mongodb/repository/refresh_token_repo.go
?? backend/internal/adapter/mongodb/repository/seller_profile_repo.go
?? backend/internal/adapter/mongodb/repository/stock_reservation_repo.go
?? backend/internal/adapter/mongodb/repository/support_repo.go
?? backend/internal/adapter/mongodb/repository/transaction.go
?? backend/internal/adapter/mongodb/repository/user_repo.go
?? backend/internal/adapter/payment/gateway.go
?? backend/internal/adapter/payment/gateway_stripe_integration_test.go
?? backend/internal/adapter/payment/gateway_test.go
?? backend/internal/app/app.go
?? backend/internal/app/application.go
?? backend/internal/app/application_integration_test.go
?? backend/internal/application/usecase/admin_usecase.go
?? backend/internal/application/usecase/admin_usecase_test.go
?? backend/internal/application/usecase/auth_usecase.go
?? backend/internal/application/usecase/auth_usecase_test.go
?? backend/internal/application/usecase/cart_usecase.go
?? backend/internal/application/usecase/cart_usecase_test.go
?? backend/internal/application/usecase/checkout_test.go
?? backend/internal/application/usecase/growth_usecase.go
?? backend/internal/application/usecase/growth_usecase_test.go
?? backend/internal/application/usecase/money.go
?? backend/internal/application/usecase/money_test.go
?? backend/internal/application/usecase/notification_fanout.go
?? backend/internal/application/usecase/notification_fanout_test.go
?? backend/internal/application/usecase/order_usecase.go
?? backend/internal/application/usecase/order_usecase_test.go
?? backend/internal/application/usecase/payment_usecase.go
?? backend/internal/application/usecase/payment_usecase_test.go
?? backend/internal/application/usecase/product_usecase.go
?? backend/internal/application/usecase/product_usecase_test.go
?? backend/internal/application/usecase/refund_reconciliation_worker.go
?? backend/internal/application/usecase/refund_reconciliation_worker_test.go
?? backend/internal/application/usecase/refund_usecase_test.go
?? backend/internal/application/usecase/seller_profile_usecase.go
?? backend/internal/application/usecase/seller_profile_usecase_test.go
?? backend/internal/application/usecase/seller_usecase.go
?? backend/internal/application/usecase/seller_usecase_test.go
?? backend/internal/application/usecase/stock_reservation_usecase.go
?? backend/internal/application/usecase/stock_reservation_usecase_test.go
?? backend/internal/application/usecase/user_usecase.go
?? backend/internal/architecture/architecture_test.go
?? backend/internal/domain/model/admin.go
?? backend/internal/domain/model/cart.go
?? backend/internal/domain/model/checkout_request.go
?? backend/internal/domain/model/growth.go
?? backend/internal/domain/model/id.go
?? backend/internal/domain/model/id_test.go
?? backend/internal/domain/model/order.go
?? backend/internal/domain/model/product.go
?? backend/internal/domain/model/refresh_token.go
?? backend/internal/domain/model/seller_profile.go
?? backend/internal/domain/model/stock_reservation.go
?? backend/internal/domain/model/user.go
?? backend/internal/platform/config/config.go
?? backend/internal/platform/config/config_test.go
?? backend/internal/platform/metrics/metrics.go
?? backend/internal/platform/metrics/metrics_test.go
?? backend/internal/platform/observability/observability.go
?? backend/internal/platform/observability/tracing.go
?? backend/scripts/test-integration.ps1
?? backend/testdata/docker-compose.integration.yml
~~~

## Commit 3 - feat(flutter): deliver layered marketplace client and customer journeys

Keep entity/provider/screen moves, generated Riverpod/GoRouter code, repository contracts, client features, settings/theme/localization, telemetry, native configuration, dependency locks, and related tests together. Generated .g.dart files belong with their source declarations.

Dependency: commit 2 for the expanded API. The central router already imports growth, checkout, seller, auth, and admin presentation code. Splitting only by feature directory would leave dependencies unresolved.

Validation from frontend/: flutter analyze; flutter test --exclude-tags integration; flutter test --tags integration --exclude-tags real-backend. Native real-backend journeys additionally require the CI fixture from commit 6 and an emulator. Native platform release builds are separate validation.

Exact snapshot manifest (185 paths). Status: M modified, D deleted, ?? untracked.

~~~text
 M frontend/analysis_options.yaml
 M frontend/android/.gitignore
 M frontend/android/app/build.gradle.kts
 M frontend/android/app/src/main/AndroidManifest.xml
 M frontend/android/app/src/main/kotlin/com/example/e_commerceapp/MainActivity.kt
 M frontend/android/app/src/main/res/values-night/styles.xml
 M frontend/android/app/src/main/res/values/styles.xml
 M frontend/android/settings.gradle.kts
 M frontend/env/dev.json
 M frontend/env/prod.json
 M frontend/env/staging.json
 M frontend/ios/Flutter/Debug.xcconfig
 M frontend/ios/Flutter/Release.xcconfig
 M frontend/ios/Runner.xcodeproj/project.pbxproj
 M frontend/ios/Runner/Info.plist
 M frontend/lib/core/config/env_config.dart
 M frontend/lib/core/constants/api_constants.dart
 M frontend/lib/core/network/dio_provider.dart
 M frontend/lib/core/router/app_router.dart
 M frontend/lib/core/settings/app_settings.dart
 M frontend/lib/core/theme/app_theme.dart
 M frontend/lib/core/widget/app_ui.dart
 M frontend/lib/features/admin/data/repositories/admin_repository_impl.dart
 M frontend/lib/features/admin/domain/repositories/admin_repository.dart
 D frontend/lib/features/admin/provider/admin_provider.dart
 D frontend/lib/features/admin/screen/admin_dashboard_screen.dart
 M frontend/lib/features/auth/data/repositories/auth_repository_impl.dart
 M frontend/lib/features/auth/domain/repositories/auth_repository.dart
 M frontend/lib/features/auth/domain/usecases/auth_usecases.dart
 D frontend/lib/features/auth/model/user_model.dart
 D frontend/lib/features/auth/provider/auth_provider.dart
 D frontend/lib/features/auth/screen/login_screen.dart
 D frontend/lib/features/auth/screen/register_screen.dart
 M frontend/lib/features/cart/data/repositories/cart_repository_impl.dart
 M frontend/lib/features/cart/domain/repositories/cart_repository.dart
 D frontend/lib/features/cart/model/cart_model.dart
 D frontend/lib/features/cart/provider/cart_provider.dart
 D frontend/lib/features/cart/screen/cart_screen.dart
 D frontend/lib/features/checkout/screen/checkout_screen.dart
 D frontend/lib/features/home/screen/home_screen.dart
 M frontend/lib/features/product/data/repositories/product_repository_impl.dart
 M frontend/lib/features/product/domain/repositories/product_repository.dart
 D frontend/lib/features/product/model/product_model.dart
 D frontend/lib/features/product/provider/product_provider.dart
 D frontend/lib/features/product/screen/product_detail_screen.dart
 D frontend/lib/features/product/widget/product_card.dart
 D frontend/lib/features/profile/screen/profile_screen.dart
 D frontend/lib/features/profile/screen/seller_apply_screen.dart
 M frontend/lib/features/seller/data/repositories/seller_repository_impl.dart
 M frontend/lib/features/seller/domain/repositories/seller_repository.dart
 D frontend/lib/features/seller/provider/seller_provider.dart
 D frontend/lib/features/seller/screen/seller_dashboard_screen.dart
 D frontend/lib/features/seller/screen/seller_product_form_screen.dart
 M frontend/lib/main.dart
 M frontend/linux/flutter/generated_plugin_registrant.cc
 M frontend/linux/flutter/generated_plugins.cmake
 M frontend/macos/Flutter/GeneratedPluginRegistrant.swift
 M frontend/pubspec.lock
 M frontend/pubspec.yaml
 M frontend/test/app_router_test.dart
 M frontend/test/auth_provider_test.dart
 M frontend/test/cart_provider_test.dart
 M frontend/test/cart_screen_test.dart
 M frontend/test/dio_provider_test.dart
 M frontend/test/login_screen_test.dart
 M frontend/test/model_use_cases_test.dart
 M frontend/test/product_provider_test.dart
 M frontend/test/register_screen_test.dart
 M frontend/test/responsive_test.dart
 M frontend/test/seller_apply_screen_test.dart
 M frontend/test/widget_test.dart
 M frontend/windows/flutter/generated_plugin_registrant.cc
 M frontend/windows/flutter/generated_plugins.cmake
?? frontend/android/key.properties.example
?? frontend/build.yaml
?? frontend/docs/flutter_architecture.md
?? frontend/integration_test/customer_journey_test.dart
?? frontend/integration_test/real_backend_auth_test.dart
?? frontend/ios/Runner/Runner.entitlements
?? frontend/l10n.yaml
?? frontend/lib/core/extensions/date_time_extensions.dart
?? frontend/lib/core/extensions/duration_extensions.dart
?? frontend/lib/core/extensions/localization_context.dart
?? frontend/lib/core/network/api_error_reference.dart
?? frontend/lib/core/network/dio_provider.g.dart
?? frontend/lib/core/network/trace_context.dart
?? frontend/lib/core/router/app_router.g.dart
?? frontend/lib/core/router/marketplace_routes.dart
?? frontend/lib/core/router/marketplace_routes.g.dart
?? frontend/lib/core/session/session_epoch.dart
?? frontend/lib/core/session/session_epoch.g.dart
?? frontend/lib/core/settings/app_settings.g.dart
?? frontend/lib/core/share/marketplace_share.dart
?? frontend/lib/core/share/marketplace_share.g.dart
?? frontend/lib/core/telemetry/firebase_config.dart
?? frontend/lib/core/telemetry/telemetry.dart
?? frontend/lib/core/testing/app_widget_keys.dart
?? frontend/lib/features/admin/presentation/providers/admin_provider.dart
?? frontend/lib/features/admin/presentation/providers/admin_provider.g.dart
?? frontend/lib/features/admin/presentation/screens/admin_dashboard_screen.dart
?? frontend/lib/features/auth/domain/entities/user_model.dart
?? frontend/lib/features/auth/presentation/providers/auth_provider.dart
?? frontend/lib/features/auth/presentation/providers/auth_provider.g.dart
?? frontend/lib/features/auth/presentation/screens/login_screen.dart
?? frontend/lib/features/auth/presentation/screens/register_screen.dart
?? frontend/lib/features/cart/domain/entities/cart_model.dart
?? frontend/lib/features/cart/presentation/providers/cart_provider.dart
?? frontend/lib/features/cart/presentation/providers/cart_provider.g.dart
?? frontend/lib/features/cart/presentation/screens/cart_screen.dart
?? frontend/lib/features/checkout/data/payment_presenter.dart
?? frontend/lib/features/checkout/domain/entities/checkout_result.dart
?? frontend/lib/features/checkout/domain/entities/payment_session.dart
?? frontend/lib/features/checkout/presentation/providers/checkout_flow_provider.dart
?? frontend/lib/features/checkout/presentation/providers/checkout_flow_provider.g.dart
?? frontend/lib/features/checkout/presentation/screens/checkout_screen.dart
?? frontend/lib/features/growth/data/repositories/growth_repository_impl.dart
?? frontend/lib/features/growth/domain/entities/growth_models.dart
?? frontend/lib/features/growth/domain/repositories/growth_repository.dart
?? frontend/lib/features/growth/presentation/providers/coupon_stack_provider.dart
?? frontend/lib/features/growth/presentation/providers/coupon_stack_provider.g.dart
?? frontend/lib/features/growth/presentation/providers/growth_provider.dart
?? frontend/lib/features/growth/presentation/providers/growth_provider.g.dart
?? frontend/lib/features/growth/presentation/screens/notifications_screen.dart
?? frontend/lib/features/growth/presentation/screens/refund_requests_screen.dart
?? frontend/lib/features/growth/presentation/screens/support_screen.dart
?? frontend/lib/features/growth/presentation/screens/wishlist_screen.dart
?? frontend/lib/features/home/presentation/screens/home_screen.dart
?? frontend/lib/features/order/data/repositories/order_repository_impl.dart
?? frontend/lib/features/order/domain/entities/checkout_inventory_status.dart
?? frontend/lib/features/order/domain/entities/order_model.dart
?? frontend/lib/features/order/domain/repositories/order_repository.dart
?? frontend/lib/features/order/presentation/providers/order_provider.dart
?? frontend/lib/features/order/presentation/providers/order_provider.g.dart
?? frontend/lib/features/order/presentation/screens/order_detail_screen.dart
?? frontend/lib/features/order/presentation/screens/orders_screen.dart
?? frontend/lib/features/order/presentation/widgets/checkout_reservation_status_card.dart
?? frontend/lib/features/order/presentation/widgets/reservation_countdown_text.dart
?? frontend/lib/features/product/domain/entities/product_model.dart
?? frontend/lib/features/product/presentation/providers/product_provider.dart
?? frontend/lib/features/product/presentation/providers/product_provider.g.dart
?? frontend/lib/features/product/presentation/screens/product_detail_screen.dart
?? frontend/lib/features/product/presentation/widgets/product_card.dart
?? frontend/lib/features/profile/presentation/screens/profile_screen.dart
?? frontend/lib/features/profile/presentation/screens/seller_apply_screen.dart
?? frontend/lib/features/seller/data/repositories/seller_storefront_repository_impl.dart
?? frontend/lib/features/seller/domain/entities/inventory_movement.dart
?? frontend/lib/features/seller/domain/entities/seller_analytics_model.dart
?? frontend/lib/features/seller/domain/entities/seller_coupon_model.dart
?? frontend/lib/features/seller/domain/entities/seller_profile_model.dart
?? frontend/lib/features/seller/domain/repositories/seller_storefront_repository.dart
?? frontend/lib/features/seller/presentation/providers/seller_product_mutation_provider.dart
?? frontend/lib/features/seller/presentation/providers/seller_product_mutation_provider.g.dart
?? frontend/lib/features/seller/presentation/providers/seller_profile_editor_provider.dart
?? frontend/lib/features/seller/presentation/providers/seller_profile_editor_provider.g.dart
?? frontend/lib/features/seller/presentation/providers/seller_provider.dart
?? frontend/lib/features/seller/presentation/providers/seller_provider.g.dart
?? frontend/lib/features/seller/presentation/providers/seller_storefront_provider.dart
?? frontend/lib/features/seller/presentation/providers/seller_storefront_provider.g.dart
?? frontend/lib/features/seller/presentation/screens/following_sellers_screen.dart
?? frontend/lib/features/seller/presentation/screens/seller_dashboard_screen.dart
?? frontend/lib/features/seller/presentation/screens/seller_product_form_screen.dart
?? frontend/lib/features/seller/presentation/screens/seller_profile_editor_screen.dart
?? frontend/lib/features/seller/presentation/screens/seller_storefront_screen.dart
?? frontend/lib/features/seller/presentation/widgets/seller_inventory_ledger_tab.dart
?? frontend/lib/l10n/app_en.arb
?? frontend/lib/l10n/app_localizations.dart
?? frontend/lib/l10n/app_localizations_en.dart
?? frontend/lib/l10n/app_localizations_th.dart
?? frontend/lib/l10n/app_th.arb
?? frontend/test/app_settings_test.dart
?? frontend/test/app_theme_test.dart
?? frontend/test/architecture/feature_layer_boundary_test.dart
?? frontend/test/catalog_toolbar_test.dart
?? frontend/test/customer_journey_app_test.dart
?? frontend/test/growth_provider_test.dart
?? frontend/test/inventory_visibility_models_test.dart
?? frontend/test/marketplace_share_test.dart
?? frontend/test/operations_provider_test.dart
?? frontend/test/order_model_test.dart
?? frontend/test/product_review_access_test.dart
?? frontend/test/refund_requests_screen_test.dart
?? frontend/test/reservation_countdown_text_test.dart
?? frontend/test/seller_product_mutation_provider_test.dart
?? frontend/test/seller_storefront_provider_test.dart
?? frontend/test/telemetry_trace_test.dart
~~~

## Commit 4 - feat(dashboard): build layered Angular admin and seller workflows

Keep replacement core/auth/admin/seller layers, shell changes, templates/styles, dependency locks, architecture tooling, unit tests, Playwright tests/config, and dashboard documentation together. Include deletions of the old API service and interceptor.

Dependency: commit 2 for live backend endpoints. Keep package.json and package-lock.json together. Colocated .spec.ts files remain with the implementation they verify.

Validation from web_dashboard/: npm run check:architecture; npm run check:types; npm run test:coverage; npm run build; npm run e2e:ci. The opt-in real-backend journey additionally uses the fixture from commit 6.

Exact snapshot manifest (77 paths). Status: M modified, D deleted, ?? untracked.

~~~text
 M web_dashboard/.gitignore
 M web_dashboard/README.md
 M web_dashboard/angular.json
 M web_dashboard/package-lock.json
 M web_dashboard/package.json
 D web_dashboard/src/app/api.service.ts
 M web_dashboard/src/app/app.config.ts
 M web_dashboard/src/app/app.html
 M web_dashboard/src/app/app.spec.ts
 M web_dashboard/src/app/app.ts
 D web_dashboard/src/app/auth.interceptor.ts
 M web_dashboard/src/index.html
 M web_dashboard/src/main.ts
 M web_dashboard/src/styles.css
 M web_dashboard/tsconfig.json
?? web_dashboard/docs/architecture.md
?? web_dashboard/docs/testing.md
?? web_dashboard/e2e/admin-dashboard.spec.ts
?? web_dashboard/e2e/real-backend.spec.ts
?? web_dashboard/playwright.config.ts
?? web_dashboard/src/app/core/auth/token-storage.service.spec.ts
?? web_dashboard/src/app/core/auth/token-storage.service.ts
?? web_dashboard/src/app/core/config/api-base-url.spec.ts
?? web_dashboard/src/app/core/config/api-base-url.ts
?? web_dashboard/src/app/core/http/api-envelope.ts
?? web_dashboard/src/app/core/http/api-error-message.spec.ts
?? web_dashboard/src/app/core/http/api-error-message.ts
?? web_dashboard/src/app/core/http/auth.interceptor.spec.ts
?? web_dashboard/src/app/core/http/auth.interceptor.ts
?? web_dashboard/src/app/features/admin/application/admin-dashboard.store.spec.ts
?? web_dashboard/src/app/features/admin/application/admin-dashboard.store.ts
?? web_dashboard/src/app/features/admin/data-access/admin-api.service.spec.ts
?? web_dashboard/src/app/features/admin/data-access/admin-api.service.ts
?? web_dashboard/src/app/features/admin/domain/admin-display.spec.ts
?? web_dashboard/src/app/features/admin/domain/admin-display.ts
?? web_dashboard/src/app/features/admin/domain/admin.models.ts
?? web_dashboard/src/app/features/admin/presentation/admin-dashboard.component.css
?? web_dashboard/src/app/features/admin/presentation/admin-dashboard.component.html
?? web_dashboard/src/app/features/admin/presentation/admin-dashboard.component.spec.ts
?? web_dashboard/src/app/features/admin/presentation/admin-dashboard.component.ts
?? web_dashboard/src/app/features/admin/presentation/admin-view.spec.ts
?? web_dashboard/src/app/features/admin/presentation/admin-view.ts
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-coupons-panel.component.html
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-coupons-panel.component.ts
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-monitoring-panel.component.html
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-monitoring-panel.component.ts
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-operations-tab.component.html
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-operations-tab.component.ts
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-orders-tab.component.html
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-orders-tab.component.ts
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-products-tab.component.html
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-products-tab.component.ts
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-refunds-panel.component.html
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-refunds-panel.component.ts
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-support-panel.component.html
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-support-panel.component.ts
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-users-tab.component.html
?? web_dashboard/src/app/features/admin/presentation/tabs/admin-users-tab.component.ts
?? web_dashboard/src/app/features/auth/application/auth.store.spec.ts
?? web_dashboard/src/app/features/auth/application/auth.store.ts
?? web_dashboard/src/app/features/auth/data-access/admin-session-storage.service.spec.ts
?? web_dashboard/src/app/features/auth/data-access/admin-session-storage.service.ts
?? web_dashboard/src/app/features/auth/data-access/auth-api.service.spec.ts
?? web_dashboard/src/app/features/auth/data-access/auth-api.service.ts
?? web_dashboard/src/app/features/auth/domain/login-result.model.ts
?? web_dashboard/src/app/features/auth/presentation/admin-login.component.html
?? web_dashboard/src/app/features/auth/presentation/admin-login.component.ts
?? web_dashboard/src/app/features/seller/application/seller-dashboard.store.spec.ts
?? web_dashboard/src/app/features/seller/application/seller-dashboard.store.ts
?? web_dashboard/src/app/features/seller/data-access/seller-api.service.spec.ts
?? web_dashboard/src/app/features/seller/data-access/seller-api.service.ts
?? web_dashboard/src/app/features/seller/domain/inventory-movement.model.ts
?? web_dashboard/src/app/features/seller/presentation/seller-dashboard.component.html
?? web_dashboard/src/app/features/seller/presentation/seller-dashboard.component.spec.ts
?? web_dashboard/src/app/features/seller/presentation/seller-dashboard.component.ts
?? web_dashboard/src/app/shared/domain/user.model.ts
?? web_dashboard/tools/check-architecture.mjs
~~~

## Commit 5 - chore(ops): configure replica-set deployment and observability

Group Docker Compose deployment changes with Prometheus targets, alerts, and Grafana provisioning. Backend tracing code remains with the backend because it is imported by application code.

Dependency: commits 1 and 2. Operational runbooks are in commit 7.

Validation from repository root: docker compose config. Review the active profiles and required environment variables before starting services; runtime telemetry verification has not been performed.

Exact snapshot manifest (4 paths). Status: M modified, D deleted, ?? untracked.

~~~text
 M docker-compose.yml
 M monitoring/prometheus.yml
?? monitoring/alerts.yml
?? monitoring/grafana/provisioning/datasources/datasources.yml
~~~

## Commit 6 - ci: verify backend and clients with integration journeys

Keep all three workflow changes and the shared disposable real-backend Compose fixture together. Stack-specific test implementations stay with their respective backend/client commits.

Dependency: commits 2 through 5. Existing CI changes run real-backend journeys, so the workflow definitions must land with their shared fixture.

Validation: inspect workflow paths and commands against checked-in manifests; run the stack checks listed above and the opt-in real-backend suites described by the workflows. No GitHub Actions run has been triggered.

Exact snapshot manifest (4 paths). Status: M modified, D deleted, ?? untracked.

~~~text
 M .github/workflows/backend.yml
 M .github/workflows/frontend.yml
?? .github/workflows/angular.yml
?? testdata/docker-compose.e2e.yml
~~~

## Commit 7 - docs: document marketplace setup and production operations

Group the root README and cross-stack deployment, marketplace-growth, Firebase, observability, and production-admin guides. Stack-specific architecture/testing guides stay in their owning commits.

Dependency: commits 1 through 6. If this plan is retained in repository history, add docs/local-change-commit-plan.md to this documentation commit; the plan is one newly created file beyond the original 443-path inventory.

Validation: check referenced files and commands, then git diff --check. Documentation describes intended/current implementation; it does not establish that runtime checks passed.

Exact snapshot manifest (6 paths). Status: M modified, D deleted, ?? untracked.

~~~text
 M README.md
?? docs/admin-production-operations.md
?? docs/firebase-observability-setup.md
?? docs/observability-runbook.md
?? docs/p3-deep-link-deployment.md
?? docs/p3-marketplace-growth.md
~~~

## Excluded local artifacts

Keep these files locally; do not stage or delete them as part of preparing commits. Proposed follow-up: add narrow ignore rules in commit 1 after review.

~~~text
?? backend/$cover
?? backend/api.exe
?? backend/build/api.exe
?? backend/coverage
~~~

## Evidence and verification boundary

Inspected: git status --porcelain=v1 -uall, git diff --stat, selected git diff --numstat, git diff --cached --stat, recent commit subjects, README.md, backend/docs/architecture.md, backend/docs/integration-testing.md, backend/internal/app/application.go, frontend/docs/flutter_architecture.md, frontend/lib/core/router/app_router.dart, frontend/pubspec.yaml, web_dashboard/docs/architecture.md, web_dashboard/docs/testing.md, web_dashboard/src/app/app.ts, web_dashboard/package.json, and the three workflow files. Canonical vault instructions, coding standards, INDEX/CURRENT and the grounded-workflow skill were also consulted.

This task validates manifest coverage and the plan document only. Application tests, builds, secret scanning, browser/emulator journeys, deployment checks, and per-commit validation have not been run. No application code has been changed.

## Execution record - 2026-11-07

The approved sequence was executed locally. Commit 1 removed backend/.env from the index while preserving its local contents and added narrow backend binary/coverage ignore rules. Deletions and replacements were staged together, with Git detecting renames. This plan itself was included in commit 7.

Verification on the complete working snapshot before the feature commits:

- Backend: go test ./..., go vet ./..., and go build ./... passed.
- Flutter: flutter analyze passed with no issues; unit/widget tests passed; the integration-tagged customer journey passed with real-backend tests excluded.
- Angular: architecture and TypeScript checks passed; 16 test files / 52 unit tests passed. Coverage: statements 91.13%, branches 87.97%, functions 86.54%, lines 90.87%. Production build passed.
- Angular Playwright: one browser smoke test passed; one opt-in real-backend test skipped. Mocked reservation requests logged 404 responses but the smoke test passed.
- Compose: root, shared E2E, and backend integration configurations validated successfully.
- Every staged commit passed git diff --cached --check. Basic private-key/live-token pattern checks on backend, Flutter, and Angular staged content found no matches; this was not a comprehensive secret audit.
- Docker engine was unavailable (Docker Desktop Linux pipe missing). Database integration, real-backend browser/device journeys, runtime monitoring, and deployment checks were not run. Native release builds, vulnerability scans, and the backend race/coverage CI variant were not run.
- Checks exercised the complete working snapshot, not isolated checkouts of each intermediate commit. GitHub Actions was not triggered by this task.

A final git -c core.longpaths=true status check revealed an additional untracked Android DEX file under ecommerce/frontend/build/ that the initial filename-too-long warning had hidden. The original 443-path inventory therefore covered visible paths only. That residual build tree was preserved and excluded through the local .git/info/exclude rule /ecommerce/frontend/build/; no repository-wide ignore rule or Git configuration change was added for it.

The historical "not performed" statements in the proposed sections describe the planning phase. This execution record supersedes those statements for the actions and checks explicitly listed above.

## Documentation and UI follow-up - 2026-11-07

The user approved current project documentation and a responsive UI pass, then
approved the remaining-screen verification and local commit grouping.

| Commit | Scope | Verification |
| --- | --- | --- |
| `02fa3a0` | Flutter contrast, touch targets, product/cart/checkout/forms, scrollable dashboard headers/tabs and regression fixtures | `dart analyze`: no issues; 189 tests passed, including the deterministic customer journey |
| `50735da` | Angular mobile navigation, filter labels, login layout, focus/contrast and viewport regressions | Architecture/types/build passed; 52 unit tests; six browser tests passed and one opt-in real-backend case skipped in the UI test run |
| `e4a95ff` | Purpose, roles, source structure, run instructions and verification boundaries | Links and owning sources reviewed; staged whitespace checks passed |

Responsive regression scenarios and remaining release gaps are documented in
[the project overview](project-overview.md). A browser check at 320 px also
confirmed that registration fields fit and the submit action is reachable by
scrolling. Temporary preview services were stopped after verification. No push
or remote CI run was performed.

## Account, address-book and email-code commits - 2026-11-30

The user approved two local commits on `main`. Thirteen files contained both the
pending Android follow-up below and the new work, so the Android-only version of
each shared file was rebuilt, committed first, and checked on its own in a
temporary worktree before `main` was moved to it.

| Commit | Scope | Verification |
| --- | --- | --- |
| `9d2bb04` | The Android verification follow-up described in the next section | Separate worktree: `dart analyze` clean; 204 tests plus the deterministic journey passed |
| `96c0be3` | Customer password policy and change, address book API/migration v17, checkout `address_id` and order snapshot, Flutter address and change-password screens, OpenAPI and docs | Go unit and disposable MongoDB integration suites; `dart analyze` clean; 225 Flutter tests plus the journey |
| `b9f2c9c` | Emailed password reset and email verification (SMTP adapter, account codes, migration v18), Flutter forgot-password and verify-email screens, seller-application gate, docs and the Git-state refresh | Go unit (including an in-process SMTP server) and disposable MongoDB integration suites; `dart analyze` clean; 235 Flutter tests plus the journey |

No push or remote CI run was performed.

## Android verification follow-up (committed as `9d2bb04`)

This section described the uncommitted working snapshot after `e4a95ff`, rather
than changing the original seven-commit inventory. It is kept as the record of
what `9d2bb04` contains.

- UI fixes cover catalog pagination wrapping, order/history/reservation layout,
  localized stock rejection, stale checkout notifications and drawer dismissal.
- Native shopping test and screenshot driver verify real API/database state:
  registration, cart, rejected stock reduction, retry, exactly one paid mock order,
  remaining stock, empty cart, persisted history after login and logout.
- Final local checks: package-root `dart analyze` clean; 205 Flutter tests passed;
  Android API 36 Thai shopping with native font scale 2.0 and keyboard checks passed.
- Updated documentation includes the current structure, commands, verification
  boundaries and the [Android run record](android-shopping-verification.md).
- These changes were committed locally as `9d2bb04` and have not been pushed.
  External Stripe/refund tests and a remote CI run are not implied by these results.

Current commands use `dart analyze`. Earlier `flutter analyze` commands and
Docker-unavailable notes above are preserved as historical execution evidence.
