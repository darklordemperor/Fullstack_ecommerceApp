# Implemented features and source map

[Current walkthrough and source-linked guides](concepts.md) · [December 24 verification](task-log.md#documentation-review)

Earlier source snapshot: **2026-12-07 (Asia/Bangkok)**, local checkout on `main`
(including image storage, shop shipping fees, order timeline, paged lists, Redis
shared rate limits, admin server-side search/status, back-in-stock alerts,
product Q&A, PDF receipts, flash sales, 8-tab Flutter admin moderation,
device push notifications with per-category preferences, the Angular admin
Sales dashboard, and review/question reporting with an admin report queue).
This is a source inventory, not a production verification report.
The [project overview](project-overview.md) retains verification evidence;
the [README](../README.md) contains startup commands.

## Repository and dependency ownership

The repository contains three application roots. Root Compose starts the Go API
and MongoDB; Flutter and Angular are launched separately. Its optional
`monitoring` profile adds Prometheus, Grafana, Jaeger, Loki (logs), Alloy,
Alertmanager and Mailpit (the local mailbox that receives alerts).

| Location | Responsibility and important files |
| --- | --- |
| `backend/cmd/api/main.go` | Process entrypoint delegating to `app.Run` |
| `backend/internal/app/app.go` | Configuration, tracing, MongoDB connection, migrations, optional demo seed through application construction, HTTP lifecycle and worker shutdown |
| `backend/internal/app/application.go` | Concrete repository/gateway/use-case injection, middleware, all route registration, six default managed workers plus optional push-delivery worker |
| `backend/internal/domain/` | `model/` entities and IDs, `ports.go` contracts, `errors.go` business errors |
| `backend/internal/application/usecase/` | Business workflows, payment/reservation reconciliation, restock alerts, Q&A, flash sales, receipts, push delivery and notification fanout |
| `backend/internal/adapter/http/` | `handler/`, `middleware/`, `httpx/`; request validation, authentication, delivery and error mapping |
| `backend/internal/adapter/mongodb/` | `db/` connection, document/ID codecs and ordered migrations; `repository/` persistence and transactions |
| `backend/internal/adapter/payment/` | Mock and Stripe implementations of payment/refund ports |
| `backend/internal/adapter/{email,imaging,storage,receipt,push,redisratelimit}/` | SMTP/log email, JPEG processor, S3/local media store, HarfBuzz PDF renderer, FCM/log push senders, Redis rate-limit buckets |
| `backend/internal/platform/` | `config/`, `metrics/`, `observability/` |
| `backend/api/openapi.yaml` | API schemas and endpoint contract |
| `frontend/lib/main.dart` | Flutter bootstrap (`Crash.init` before `runApp`, then `AnalyticsLog.init` and `PushSetup.init`) and app shell; Crashlytics is used only in `core/telemetry/crash_service.dart`, which also sends uncaught framework and async errors through the SDK handlers |
| `frontend/lib/core/` | Config/constants, Dio, paging, feedback, push gateway, storage datasources, session, router, sharing, settings, theme, responsive UI, telemetry, extensions and widget test keys |
| `frontend/lib/features/` | Fourteen feature roots, listed below; `data`, `domain`, `presentation` layers where needed |
| `frontend/lib/l10n/` | EN/TH ARB resources and generated localization classes |
| `web_dashboard/src/app/` | Root composition/configuration, `core/`, `shared/domain/`, and layered auth/admin/seller features |
| `backend/scripts/`, `backend/testdata/` | Disposable backend MongoDB integration harness |
| `frontend/scripts/` | Android CI auth/shopping orchestration and command-stub failure/cleanup contracts |
| `testdata/` | Cross-client API/MongoDB disposable Compose fixture |
| `.github/workflows/` | Separate backend, Flutter and Angular CI definitions |
| `monitoring/`, `docs/` | Monitoring configuration and operational/deployment runbooks |

Go domain/application code owns business contracts; adapters own HTTP, BSON,
MongoDB ObjectIDs and provider integration. The composition root connects them.
Flutter repositories implement domain contracts; annotated Riverpod providers
compose dependencies and state. Angular data-access services map HTTP contracts,
signal stores coordinate state, and standalone OnPush components render it.
See the [Go](../backend/docs/architecture.md),
[Flutter](../frontend/docs/flutter_architecture.md) and
[Angular](../web_dashboard/docs/architecture.md) architecture guides for rules.

## Client capability matrix

An API capability does not imply every client exposes it. These distinctions
come from Flutter screens/repositories and Angular feature composition.

| Capability | Flutter | Angular dashboard |
| --- | --- | --- |
| Authentication | Customer registration, login, bootstrap/refresh/logout | Admin and approved-seller login/session |
| Catalog and storefronts | Catalog/search/filter/sort, product details, variants, product questions and answers, seller storefronts and share links | Product moderation view for admins; admin question moderation |
| Shopping | Wishlist, voucher wallet, comparing up to four products, back-in-stock alerts, flash sales (home rail, sale prices, countdown), quantity discounts, recently viewed, cart, selected-line checkout/buy-now, address-book delivery selection, coupons, payment presentation | No customer shopping surface; sellers see restock demand |
| Customer after-sales | Order history/detail, PDF receipts, checkout/reservation status, changing the address before packing, reviews, notifications, support with photos, refunds, chat, returns and exchanges with photos | Admin support/refund operations and returns overview |
| Seller management | Products, orders/fulfillment, analytics, stock ledger, coupons, customer questions inbox, review replies, returns, CSV imports and updates, hidden and planned products, shipping many orders at once, order search, stock forecast, quantity discounts, flash sales, shop staff, shop holidays, news to followers, payouts (balance, ledger, payout account), storefront editor | Seller stock ledger and restock-demand card |
| Admin moderation | Summary and nine tabs: users (`search`, `status`), products (`search`), orders (`search`), support (reply, status, priority), refunds (approve/reject with note, provider recheck), questions (search, audited removal with a reason), reports (open/dismissed/removed, dismiss, remove review, photo, question, chat message or shop news with a reason), flash sales (status filter, audited cancel) and returns | Users (`search`, `status`), products (`search`), orders, plus operations panels including reported content |
| Advanced administration | Not in Flutter: monitoring summary, coupons, audit log, reservation issues, sales dashboard, admin creation | Sales tab (7/30/90-day or custom Bangkok-day ranges up to 366 days, totals, plain SVG daily GMV and order charts with summaries and a day table, top sellers and products, commission, refunds, cancellations, CSV export), reservation/payment operations, audit logs, campaign/redemption views, questions (search, audited delete), flash sales (status filter, audited cancel), payouts (balances, record with transfer reference, history, audited account read), support, refunds/recheck, two-step sign-in, manager-only admin creation, access changes and second-step reset |
| Language/settings | EN/TH via ARB/gen-l10n (`context.l10n`, parity-tested; `tr` helper removed), persisted theme/language | Browser UI with system-following dark mode; do not assume Flutter localization coverage |

Flutter's seller dashboard has nine tabs: products, orders, analytics, stock
ledger, coupons, questions, reviews, flash sales and payouts. Its storefront editor is a separate route.
Angular's root `app.html` chooses admin, seller or login from `AuthStore`;
these are composed surfaces rather than a copy of Flutter's route tree.

## Feature catalog and backend owners

Use-case filenames below are relative to
[`backend/internal/application/usecase/`](../backend/internal/application/usecase/).
Flutter feature names are relative to `frontend/lib/features/`.

| Feature | Implemented behavior | Primary source ownership |
| --- | --- | --- |
| Accounts/session | Customer registration, bcrypt passwords with a shared policy (8+ characters, at most 72 bytes, a letter and a digit; `password_policy.go` mirrored by Flutter `PasswordPolicy`), access JWTs, hashed opaque refresh tokens, rotation, logout, signed-in password change that ends other sessions, emailed 6-digit codes for password reset and email verification (HMAC-stored, 10 minutes, single use, 5 attempts, 60-second resend cooldown), customer self-service account deletion (password re-check; refused for open orders/refunds, sellers and admins; one transaction erases personal data and anonymizes retained orders and reviews), PDPA consents (registration must accept the current privacy policy version; optional marketing consent off by default; both changeable later), a personal-data JSON export, banned-account rejection | `auth_usecase.go`, `account_usecase.go`, `account_deletion_usecase.go`, `account_erasure_repo.go`, `privacy_usecase.go`, `personal_data_repo.go`, `adapter/email`; Flutter `auth`, `privacy`; Angular `features/auth` |
| Profile/seller application | Read/update own profile, seller application and admin approval | `user_usecase.go`; Flutter `profile`; admin handlers |
| Address book | Up to 10 embedded entries with recipient, Thai phone and structured location; one default; optimistic-concurrency writes; legacy `address` field mirrors the default; legacy profile edits update the default's location; `needs_review` for converted free-text entries. Flutter: address book and form screens, checkout "Deliver to" card with a picker sheet sending `address_id`, order detail recipient/phone. Profile edits omit `address`, so they never overwrite the book | `address_usecase.go`, `user_repo.go`, `address_handler.go`, migration v17; Flutter `address` |
| Product catalog | Search, category, sort, price range and page metadata; detail, images, rating/view/wishlist/sales counters | `product_usecase.go`, `product_repo.go`; Flutter `product` and `home` |
| Product variants | Stable variant IDs, SKU, option map, price, stock and active state; required variant selection for variant products | `domain/model/product.go`, `product_usecase.go`, `cart_usecase.go`; Flutter product/form/cart screens |
| Cart | Add/update/remove/clear, quantity checks, product/variant line identity, refreshed server product details | `cart_usecase.go`; Flutter `cart` |
| Checkout/buy-now | All or selected cart lines, direct purchase, seller-grouped pending orders, durable idempotency, stock holds and coupon reservations | `cart_checkout.go`, `payment_usecase.go`; Flutter `checkout` and cart providers |
| Orders/fulfillment | Customer-owned history/detail/status; seller-scoped processing, shipment and delivery updates with notifications | `order_usecase.go`; Flutter `order` and seller dashboard |
| Order receipts | A4 PDF per paid order (refunded ones included) in English or Thai: seller, delivery snapshot, lines with variants, shop/platform discounts and coupon codes, shipping, total, Bangkok-time dates (Buddhist era in Thai); "not a tax invoice". HarfBuzz shaping (go-text/typesetting) and a small PDF writer embedding the OFL Prompt font, with a ToUnicode map so text copies out | `receipt_usecase.go`, `adapter/receipt/`, `receipt_handler.go`; Flutter order detail "Download receipt" (share sheet) |
| Reviews | Public review list/summary; authenticated eligibility; create/update review only after a delivered purchase; up to 3 photos per review (upload needs the delivered purchase, only the API's own review uploads attach, erasure removes them and deletes unshared files) | `engagement_usecase.go`, `image_usecase.go` (`ReviewPhotoKey`, `DeleteReviewPhotos`), `account_deletion_usecase.go`; Flutter product detail, `review_photo_widgets.dart` (form, thumbnails, full-screen viewer) |
| Wishlist/recent history | Wishlist membership/list, recently viewed records and product counters | `engagement_usecase.go`, `engagement_repo.go`; Flutter `growth` and product providers |
| Order search for shops | The shop's orders by product, customer, tracking or order number and by status, with the rules of the customer's own list | `order_repo.go` (`orderListFilter`); Flutter `OrderFilterBar`, `SellerOrdersTab` |
| Cart reminders | One notification when a cart was left alone for three days, about what can still be bought; a switch turns it off | `cart_reminder_usecase.go`, `cart_reminder_repo.go`; Flutter `PushPreferencesCard`, `CartPushTarget` |
| Expiry reminders | One notification two weeks before points expire (with all that go within a month) and two days before saved vouchers end; one switch | `expiry_reminder_usecase.go`, `expiry_reminder_repo.go`, migration v50; Flutter `PushPreferencesCard`, `PointsPushTarget`, `VouchersPushTarget` |
| Delivery dates | A shop's packing days (its weekly and single days off skipped) and delivery days become a date range on the product page, at checkout and on the order, which keeps what it promised | `delivery_estimate.go`, `shop_days_off.go`, `cart_shipping.go`; Flutter `ShopDaysOffFields`, `DeliveryWindowLine`, `DeliveryTimesFields` |
| Automatic chat answer | A shop's own text, sent once in 12 hours per chat while it is closed, off or on holiday; the customer's message stays unread for the shop | `chat_auto_reply_usecase.go`, `chat_auto_reply.go`; Flutter `ChatAutoReplySheet` (shop chats) |
| Specifications and size table | Facts (material, weight…) and measurements per size on the product page; the comparison shows a line per fact | `product_details.go`; Flutter `ProductDetailsFields` (product form), `ProductSpecificationsPanel`, `ComparisonTable` |
| Shared wishlist | A customer makes a link to the wishlist, sends it and can switch it off; whoever opens it sees products only | `wishlist_share_usecase.go`, `wishlist_share_repo.go`; Flutter `WishlistSharePanel`, `SharedWishlistScreen` |
| Shop cancels a paid order | The owner cancels before shipping, with a reason; the customer is refunded in full without an admin, stock and vouchers come back. Of several products some can be cancelled alone: they become their own order (`split_from`) and the rest ships | `shop_cancel_usecase.go`, `Order.SplitLines`, `RefundReconciliationWorker.submitOne`, migration v54; Flutter `ShopCancelButton` (shop orders) |
| Home banners | Admins write banners with a picture, a time window and something to open; customers see them on top of the home page. Admins read how often each was shown and tapped, never by whom | `home_banner_usecase.go`, `home_banner_repo.go`; Angular `AdminBannersPanelComponent`; Flutter `HomeBannerRail` |
| Change several products | The shop ticks products and hides, shows or moves them to a category together | `product_bulk_usecase.go`; Flutter `ChangeProductsScreen` |
| Ship alerts | The shop hears in the morning which orders must leave that day; the next day the customer hears that it takes longer | `ship_alert_usecase.go`, `ship_alert_repo.go`, migration v52; Flutter `ShipByLine` (shop orders) |
| Confirm receipt | The customer says that a shipped order arrived; it is delivered from then on and the shop is told | `order_usecase.go` (`ConfirmReceived`); Flutter `OrderReceivedButton` (order page) |
| Loyalty points | 1 point per 100 baht paid, given after the 14 days for returns, spent at checkout, corrected after refunds | `model/points.go`, `points_usecase.go`, `points_repo.go`, migration v49; Flutter `PointsScreen` (`/points`, from Account), `CheckoutPointsTile`; totals in the Angular Sales tab (`sales_report_repo.go`, migration v51) |
| Bundles | 2-5 products of a shop for 1-90% less when bought together; applied at checkout | `model/bundle.go` (`ApplyBundles`), `bundle_usecase.go`; Flutter `SellerBundlesScreen` (`/seller/bundles`, from Coupons), `BundleOffersSection` on the product page |
| Shop page sections | Featured products and the shop's own sections above its bestsellers | `shop_section_usecase.go`; Flutter `ShopSectionsScreen` (`/seller/shop-sections`, from Products), `ShopSectionRails` |
| Stock forecast | About how many days each product and variant lasts at the pace of the last 30 days, soonest first; sellers and staff who manage products | `stock_forecast.go`, `order_repo.go` (`SellerLinesSold`); Flutter `StockForecastScreen` |
| Back-in-stock alerts | Subscribe on a sold-out product (409 when in stock); a sweep worker sends one `back_in_stock` notification when stock returns by restock or released reservations; per-product seller demand; exported and erased with the account | `restock_alert_usecase.go`, `restock_alert_repo.go`; Flutter product detail, notifications and seller products tab; Angular seller restock-demand card |
| Content reports | Signed-in users report a review or question once (not their own) with a reason and optional note from a flag on the product page; reported content stays public until an admin acts. The admin queue groups reports per item (counts per reason, latest notes, current content); dismiss, or remove the review (rating recomputed), one review photo or the question with a reason: audited, reports closed as actioned, author told in-app (`content_removed`, worded by the app in EN/TH); unshared photo files deleted. Reports are exported (format 8) and erased with the reporter's account; the demo seed adds two | `content_report_usecase.go`, `admin_moderation_usecase.go`, `content_report_repo.go`, `content_report_handler.go`, migration v26; Flutter `content_report_widgets.dart`, admin `admin_reports_tab.dart`; Angular `admin-reports-panel.component`, `admin-reports.store.ts` |
| Product Q&A | Public questions on a product (10-500 characters, signed in, not on your own product, at most 3 unanswered per customer and product); the seller answers or edits the answer (2-1000 characters) from an unanswered-first inbox; `product_question` and `question_answered` notifications; admin search and audited deletion; kept as "Deleted user" on account erasure; in the personal-data export (format 3); the demo seed adds answered and open questions | `product_question_usecase.go`, `product_question_repo.go`, `product_question_handler.go`, migration v20; Flutter product detail Q&A section and seller Questions tab; Angular admin questions panel |
| Customer-shop chat | One private conversation per customer and shop, started by the customer from a product page (the product rides on the message); both sides write 1-1000 characters; only participants read (others 404) and reading marks it read; one `chat_message` notification per unread burst (pushed under the questions preference); per-user write limit; an open chat follows the `/conversations/{id}/events` Server-Sent Events stream (shared across instances when Redis is configured) instead of polling; block, report and admin removal of messages; export format 9 and deletion with the customer account; the demo seed adds one chat; migration v27 | `chat_usecase.go`, `chat_repo.go`, `chat_handler.go`, `migrate_chat.go`; Flutter `chat` (`/chats`, `/chats/:id`, Account → Chats / Shop chats, product page "Chat with shop", notification tap) |
| Returns and exchanges | A paid order delivered within 14 days, all of it or chosen lines and units (a partial return refunds the items less their share of discounts, no shipping; the order stays delivered with refunded_satang and the seller ledger reverses that share), without a refund request, one return per order; refund or exchange with a reason; shop approves (instructions) or rejects (reason), customer records the return parcel or cancels, shop confirms receipt; a refund return opens the normal refund request (admin approval), an exchange ends with the replacement parcel; conditional status transitions; return_update notifications to both sides; open returns block account deletion; export format 10; admins list every shop's returns (`GET /admin/returns`, open oldest-update first; Angular Operations panel, read-only); the shop puts a received refund return back into stock once (restocked inventory movements; exchanges never); migrations v28 to v30 | `return_usecase.go`, `return_repo.go`, `return_handler.go`, `migrate_returns.go`, `RefundUsecase.CreateForReturn`, `ReturnUsecase.AdminReturns`; Angular `admin-returns-panel`; Flutter `returns` (`/returns`, Account → Returns / Shop returns, order page "Return or exchange", notification tap) |
| Storefronts/follows | Public shop directory/profile/products/vouchers, seller profile editing, follow/unfollow, per-follow notification preference and follow rewards | `seller_profile_usecase.go`; Flutter seller storefront/editor/following screens |
| Flash sales | A seller schedules 5-90% off one product for 15 minutes to 7 days (starting within 30 days) with 1-10000 sale units and a 1-10 per-customer limit; no overlapping sales per product. `FlashSaleProducts` attaches the running sale to shopper reads, so catalog, cart, coupon quotes and checkout use the sale price (variants take the same percentage, rounded half up). Checkout claims units and the allowance in its transaction (409 `flash_sale_limit`); payment redeems; cancel, expiry and failed payment release. A sold-out sale reverts to the regular price; refunds do not return units. Seller and admin cancel (admin audited); the demo seed runs two sales | `flash_sale_usecase.go`, `flash_sale_pricing.go`, `flash_sale_repo.go`, `flash_sale_handler.go`, migration v21; Flutter `flash_sale` (home rail, product banner, seller tab), product card and cart prices; Angular admin flash sales panel |
| Promotions | Platform/shop/product coupons, fixed/percent discounts, scope, scheduling/status, visibility, min spend, usage/per-user/budget limits, reservation/redemption/release; customers save shop vouchers and checkout suggests the one that saves the most | `coupon_usecase.go`, `coupon_quote_usecase.go`, `coupon_wallet_usecase.go`, `coupon_repo.go`, migration v44; Flutter coupon stack, `voucher` feature and seller UI; Angular admin coupons |
| Notifications | In-app list/unread count, mark one/all read; payment/shipment/support/refund events and follower product/voucher fanout | `notification_usecase.go`, `notification_fanout.go`; Flutter notifications |
| Wishlist deals | `price_drop` when a seller cuts the regular price by 5% or more (one per product, customer and day) and `wishlist_flash_sale` when a flash sale starts, sent to the product's wishlisters through the outbox; skipped if the price went back up, the sale was cancelled/sold out/ended, or the seller cannot sell; own `wishlist_deals` push preference | `ProductUsecase.enqueuePriceDrop`, `FlashSaleUsecase.WithWishlistAlerts`, `NotificationFanoutWorker.WithWishlistAudience`, `model/price_alert.go`; Flutter notifications (open the product) and push preferences |
| Seller payouts | Ledger of sales (on delivery: items after the shop discount, 5% default commission, plus shipping; pending 7 days by default), refund reversals and recorded payouts; balances can go negative after a refund; private payout account (masked for the seller, audited full read for admins, in the seller export); per-seller lock against double payouts; idempotent startup backfill | `payout_usecase.go`, `payout_repo.go`, `payout_handler.go`, `AdminUsecase.RecordPayoutAs`, migration v23; Flutter `payout` (seller tab); Angular admin payouts panel |
| Seller reporting | Product/order/statistics views, date-bounded analytics with daily/top-product metrics, inventory movement history | `seller_usecase.go`; Flutter seller dashboard; Angular seller ledger |
| Support | Customer ticket creation/list/replies; admin replies, priority and status management | `support_usecase.go`, `support_repo.go`; Flutter support; Angular support panel |
| Refunds | Customer request, risk signals/manual review, admin resolution, idempotent provider submission, webhook and leased lookup reconciliation | `refund_usecase.go`, `refund_reconciliation_worker.go`; Flutter refunds; Angular refund panel |
| Admin sales report | Platform sales for inclusive Asia/Bangkok days: GMV and paid orders by payment day (refunded orders stay in GMV), units, average order, top 10 sellers by GMV and products by line sales, net commission from the payout ledger (sales less refund reversals), completed refunds and pre-payment cancellations per day; 400 `invalid_sales_range` beyond 366 days. CSV export in the browser with a spreadsheet-formula guard | `admin_sales_usecase.go`, `sales_report_repo.go`, `admin_sales_handler.go`, migration v25; Angular `admin-sales.store.ts`, `sales-report.ts`, `sales-chart.ts`, `admin-sales-tab.component` |
| Admin operations | Moderation, seller approvals, order/payment queries, expired/stuck reservations, coupon redemptions, audit trail, bounded admin creation and admin access changes by an `admin_manager` (password re-check, reason, sessions ended on removal, never their own) | `admin_usecase.go`, `admin_access_usecase.go`, `admin_operations_repo.go`; Flutter basic admin; Angular admin feature |
| Sharing/telemetry | Product/seller landing pages, Android/Apple association files, typed Flutter links/share actions, correlation/trace IDs and opt-in Firebase | Marketplace link handler; Flutter `core/router`, `core/share`, `core/telemetry`; backend platform |

### Access and session rules

Protected API requests validate the access token and reload the account, so a
ban can take effect before JWT expiry. Seller routes additionally require the
seller role and approved seller status. Admin routes require `admin`; creating
an admin also requires `admin_manager`. Resource use cases/repositories enforce
ownership for customer orders and seller mutations.

Refresh-token reuse revokes that user's refresh records; logout revokes the
provided refresh token. A password change deletes (rather than revokes) the
user's refresh records, so other devices presenting their old token are not
treated as reuse and cannot sign out the device that made the change. The
stored `password_changed_at` makes the auth middleware reject access tokens
issued before the change with 401; JWT issue times have one-second precision,
so a token issued in the same second as the change stays valid until expiry.
Flutter stores access/refresh tokens through secure
storage. Angular uses `localStorage` for its tokens and cached user through
separate core token and feature session services. These are different storage
implementations; neither cached roles nor router redirects replace API checks.

## Flutter features and navigation

The nineteen feature roots are `address`, `admin`, `auth`, `cart`, `chat`,
`checkout`, `flash_sale`, `growth`, `home`, `order`, `payout`, `privacy`,
`product`, `profile`, `push`, `recommendation`, `returns`, `seller` and `voucher`. `home` and `profile` currently compose
presentation code without a full set of data/domain subfolders.

Route sources:
[`app_router.dart`](../frontend/lib/core/router/app_router.dart) and
[`marketplace_routes.dart`](../frontend/lib/core/router/marketplace_routes.dart).

| Paths | Screen/workflow |
| --- | --- |
| `/splash`, `/login`, `/register` | Session bootstrap and account entry |
| `/home` | Catalog and shopping navigation |
| `/products/:id`, `/sellers/:seller` | Public marketplace product/shop detail |
| `/cart`, `/checkout` | Cart and checkout; checkout accepts `productId`, `variantId`, `quantity`, `cartLineIds` query parameters |
| `/orders`, `/orders/:id` | Customer history and detail |
| `/wishlist`, `/following`, `/notifications` | Saved products, followed shops and inbox |
| `/support`, `/refund-requests` | Customer service and refund requests |
| `/chats`, `/chats/:id` | Chats with shops (`seller=true`: the shop's inbox) and one conversation (`title`, `seller` query) |
| `/profile`, `/seller-apply` | Account editing and seller application |
| `/change-password` | Signed-in password change (typed route, opened from profile) |
| `/forgot-password` | Signed-out password reset with an emailed code (typed route from login; allowed without a session) |
| `/change-email` | Signed-in email address change with a code to the new address (typed route, opened from profile) |
| `/verify-email` | Signed-in email verification (typed route from profile and seller application) |
| `/delete-account` | Signed-in customer account deletion (typed route from profile; hidden for admins) |
| `/privacy-policy` | Privacy policy text (typed route; public for signed-in and signed-out users, linked from registration) |
| `/privacy` | Signed-in Privacy & data: policy acceptance, marketing consent, personal-data download (typed route from profile) |
| `/addresses`, `/addresses/form` | Address book and create/edit form (`id` query); typed routes opened from profile and checkout |
| `/seller`, `/seller/product`, `/seller/import`, `/seller/profile` | Seller dashboard, product create/edit (`id` query), products from a CSV file, storefront editor |
| `/admin` | Flutter admin dashboard |

Signed-in customers move between five tabs of a stateful shell route
(`MainShellRoute`, drawn by
[`main_navigation_shell.dart`](../frontend/lib/core/router/main_navigation_shell.dart)):
Home `/home`, Wishlist `/wishlist` (with a Following tab for followed shops),
Cart `/cart` (count badge), Notifications `/notifications` (unread badge) and
Account `/profile` (orders, refunds, support, seller dashboard, address book,
privacy, theme and language). Compact and medium windows show a floating tab
bar, expanded windows a `NavigationRail`; there is no drawer. Each
tab keeps its own navigator. Every other page stays a top-level route on the
root navigator, so it covers the bar and popping it returns to the tab. Reach
a tab from outside the shell with `go`, never `push` (a push stacks a second
shell). Tapping the open tab returns it to its first page and scrolls it to
the top (`tabReselectProvider`, `ScrollToTopOnReselect` in
[`tab_reselect.dart`](../frontend/lib/core/router/tab_reselect.dart)).

The floating bar (`MainFloatingNavigationBar`) is a fully rounded card in
the brand gradient, inset from the screen edges, with one surface circle
that slides to the open tab (icon and label in the primary colour) and a
selection haptic on a tab change. It hides while a page scrolls down and
returns on scroll up, at the top or on a tab change; it never hides for
screen-reader users, and reduced motion skips its animations. Each tab is
one screen-reader node ("Cart, 1 item, Tab 3 of 5"). Pages run behind it
(`extendBody`) and get its height as bottom padding in `MediaQuery`: a tab
page whose list sets its own `padding` must add it with
`context.clearBottomInset(...)`, and a sliver page ends with a
`context.bottomInset` spacer
([`scroll_insets.dart`](../frontend/lib/core/extensions/scroll_insets.dart));
`test/tab_bar_overlay_test.dart` checks every tab. Golden images live in
`frontend/test/goldens/` (`tab_bar_golden_test.dart`). They are made and
compared on Linux only (Windows anti-aliases the test font's edges
differently); regenerate them with `frontend/scripts/update-goldens.ps1`.

Only product and seller detail paths are anonymous marketplace exceptions.
The public API catalog does not make `/home` anonymously navigable. Other
unauthenticated destinations redirect to login with a local `next` target.
Admins redirect to `/admin` except when opening the public marketplace details.
Seller authorization is enforced by the API; do not infer an additional seller
role guard from the general router redirects.

Order providers poll active history after 12 seconds and active detail after
5 seconds for pending payment or 12 seconds otherwise. Delivered, cancelled and
refunded orders stop active polling. This is timer-based refresh, not a socket
subscription. Account-scoped providers watch the session epoch to reset state.

## HTTP surface

All paths in this table are relative to `/api/v1`. Exact registration is in
[`application.go`](../backend/internal/app/application.go); payload schemas are
in [OpenAPI](../backend/api/openapi.yaml). Braces indicate route parameters.
This groups the registered surface without replacing request/response schemas.

| Access | Methods and paths | Purpose |
| --- | --- | --- |
| Public/token exchange | `POST /auth/register`, `/auth/login`, `/auth/refresh`, `/auth/logout` | Accounts and refresh lifecycle |
| Public | `POST /auth/password/forgot` (202 for a valid email unless rate limited), `/auth/password/reset` | Emailed-code password reset |
| Provider verification | `POST /payments/stripe/webhook` | Signature-verified payment/refund delivery |
| Authenticated, mock provider only | `POST /payments/mock/confirm` | Explicit development payment confirmation |
| Public | `GET /products` (`min_price`, `max_price`, `min_rating` 1-5), `/products/{id}`, `/products/{id}/reviews` | Catalog, detail and reviews |
| Public | `GET /products/suggestions` (`q`) | Products and shops completing a search while it is typed |
| Authenticated | `GET /products/{id}/review-eligibility`; `PUT /products/{id}/reviews`; `POST /products/{id}/reviews/photos` | Delivered-purchase review access and review photos |
| Authenticated | `GET`, `PUT`, `DELETE /products/{id}/restock-alert` | Back-in-stock subscription on sold-out products |
| Authenticated | `POST /reports` | Report a review, question or another participant's chat message to the admins |
| Authenticated | `GET /products/{id}/reviews/helpful`; `PUT`, `DELETE /reviews/{id}/helpful` | "Helpful" votes on reviews (`GET /products/{id}/reviews?sort=helpful` lists the most voted first) |
| Approved seller | `POST /products`; `PUT`, `DELETE /products/{id}` | Own product mutations |
| Public | `GET /sellers`, `/sellers/{seller}`, `/sellers/{seller}/products`, `/sellers/{seller}/vouchers` | Shop discovery and public projections |
| Authenticated | `GET /sellers/{seller}/follow-status`; `PUT`, `DELETE /sellers/{seller}/follow`; `PATCH /sellers/{seller}/follow/notifications` | Follow state and notification preference |
| Authenticated | `GET`, `PUT`, `DELETE /users/me`; `PUT /users/me/password`; `POST /users/me/email/verification`, `/users/me/email/verify`; `POST /users/seller-apply` (verified email required); `GET /users/me/followed-sellers` | Account, deletion, password change, email verification and following |
| Authenticated | `GET`, `PUT /users/me/consents`; `GET /users/me/export` | Consents and personal-data export |
| Authenticated | `GET`, `POST /users/me/addresses`; `PUT`, `DELETE /users/me/addresses/{id}`; `PUT /users/me/addresses/{id}/default` | Address book |
| Admin | `POST /users/seller-approve/{id}` | Additional seller approval route |
| Authenticated | `GET /cart`; `POST /cart/add`; `PUT /cart/update`; `DELETE /cart/remove/{product_id}`, `/cart/clear` | Cart |
| Authenticated | `POST /cart/checkout`, `/cart/buy-now` | Stock reservation, orders and payment session |
| Authenticated | `POST /cart/shipping-quote` | Per-shop delivery charges for selected lines |
| Authenticated | `POST /users/me/profile-image`; approved seller `POST /seller/images` (multipart `file`) | Image uploads stored outside MongoDB |
| Authenticated owner | `GET /orders`, `/orders/{id}`, `/orders/{id}/checkout-status`, `/orders/{id}/receipt` (PDF, `lang`); `POST /orders/{id}/payment`, `/orders/{id}/cancel`, `/orders/{id}/refund-requests`; `GET /refund-requests` | Orders, holds, pay-again/cancel of unpaid checkouts, refunds |
| Public | `GET /products/{id}/related` | Bought together and similar products |
| Authenticated | `GET /wishlist`, `/wishlist/{product_id}`; `PUT`, `DELETE /wishlist/{product_id}`; `GET /recently-viewed`; `PUT /recently-viewed/{product_id}`; `GET /recommendations` | Engagement |
| Authenticated | `POST /promotions/quote`, `/promotions/stack-quote`, `/promotions/suggestion`; `GET /users/me/vouchers`; `PUT`, `DELETE /users/me/vouchers/{id}` | Server-priced promotion quotes and the voucher wallet |
| Authenticated | `GET /notifications`; `PUT /notifications/read-all`, `/notifications/{id}/read` | Inbox |
| Authenticated owner | `GET`, `POST /support/tickets`; `POST /support/tickets/{id}/messages` | Customer tickets |
| Approved seller | `GET /seller/products`, `/seller/orders`, `/seller/inventory-movements`, `/seller/restock-demand`, `/seller/stock-forecast`, `/seller/stats`, `/seller/analytics` | Seller reads/reporting |
| Approved seller | `GET /seller/parcel-carriers` | Carriers whose parcels are followed automatically |
| Approved seller | `POST /seller/products/import` | Check (`dry_run`) or add products from a CSV file |
| Approved seller owner | `PUT /seller/orders/{id}/fulfillment`; `POST /seller/orders/{id}/cancel`; `GET`, `PUT /seller/profile`; `GET`, `POST /seller/coupons`; `PATCH /seller/coupons/{id}/status` | Seller operations |
| Admin | `GET /admin/stats`, `/admin/users` (`search`, `status`), `/admin/products` (`search`), `/admin/orders` (`search`) | Basic administration |
| Admin | `GET /admin/sales` (`from`, `to`: inclusive Bangkok dates) | Sales dashboard |
| Authenticated | `POST /orders/{id}/buy-again` | A past order's products back in the cart at today's price, with what could not be added |
| Seller | `PUT`, `DELETE /seller/holiday` | Close the shop until its return date, or open it again |
| Seller | `GET /seller/products/export`; `POST /seller/products/update-file` (`dry_run`) | Change prices and stock of many products in a CSV file |
| Seller | `GET /seller/reviews` (`status` all or unreplied); `PUT`, `DELETE /seller/reviews/{id}/reply` | The shop's one public reply to each review of its products |
| Admin | `GET /admin/reports` (`status`, `type`); `POST /admin/reports/{type}/{id}/dismiss`; `DELETE /admin/reviews/{id}`, `/admin/reviews/{id}/photos` (`url`), `/admin/reviews/{id}/reply`, `/admin/questions/{id}` (all with `reason`) | Report queue and audited content removal |
| Admin | `GET /admin/operations/summary`, `/admin/operations/orders`, `/admin/operations/reservations`, `/admin/audit-logs`, `/admin/coupons/{id}/redemptions` | Operations and audit |
| Admin manager | `POST /admin/admin-accounts` | Create standard admin accounts |
| Admin | `PUT /admin/seller-applications/{id}/approve`, `/admin/users/{id}/ban`; `DELETE /admin/products/{id}` | Moderation |
| Admin | `GET`, `POST /admin/coupons`; `PATCH /admin/coupons/{id}/status` | Campaign administration |
| Admin | `GET /admin/support/tickets`; `POST /admin/support/tickets/{id}/messages`; `PUT /admin/support/tickets/{id}/status` | Ticket operations |
| Admin | `GET /admin/refund-requests`; `PUT /admin/refund-requests/{id}`; `POST /admin/refund-requests/{id}/reconcile` | Refund decisions and scheduled provider recheck |
| Public / authenticated | `GET /products/{id}/questions`; `POST /products/{id}/questions` (signed in) | Product questions and answers |
| Approved seller owner | `GET /seller/questions` (`status=unanswered`); `PUT /seller/questions/{id}/answer` | Seller question inbox |
| Admin | `GET /admin/questions` (`search`); `DELETE /admin/questions/{id}` | Question moderation (audited) |
| Public | `GET /flash-sales` | Products on sale now, ending soonest first |
| Approved seller owner | `GET`, `POST /seller/flash-sales`; `POST /seller/flash-sales/{id}/cancel` | Seller flash sales |
| Admin | `GET /admin/flash-sales` (`status`); `POST /admin/flash-sales/{id}/cancel` | Flash sale oversight (cancel audited) |
| Authenticated | `PUT /users/me/push-tokens`; `DELETE /users/me/push-tokens/{token}`; `GET`, `PUT /users/me/notification-preferences` | Device push token registration, per-category push preferences and the order-email switch (`order_emails`; paid, shipped, delivered, refunded) |

Outside the API prefix, `GET /healthz`, `/readyz`, `/metrics` expose operations.
`GET /products/:id` and `/sellers/:seller` serve share landing pages;
`/.well-known/assetlinks.json`, `/.well-known/apple-app-site-association` and
`/apple-app-site-association` serve platform associations. Operational/root
routes are registered outside the API rate-limiter group; the two share pages
have a per-IP limit of their own (the `RATE_LIMIT_*` values in a separate
bucket), since they read MongoDB for anyone holding a link. Follow, unfollow
and follow-alert toggles, and the two coupon quote endpoints, are also limited
per signed-in user across IPs (`USER_ACTION_RATE_LIMIT_*`, default 20 at once
then 120 per hour, one bucket per group) against follower-count churn and
coupon-code guessing. Follow rewards are already granted once per customer and
shop.

Catalog query parameters are `search`, `category`, `sort`, `page`, `limit`,
`min_price` and `max_price`. HTTP price filters are baht and convert to satang.
Product and shop search split `search` on spaces (at most 5 terms). Terms
containing Thai are literal, case-insensitive substring matches on the text
index's fields (every one must match), because MongoDB's text index has no Thai
word breaking and Thai is written without spaces; other terms keep the text
index's word search, and `sort=relevance` uses its score only when there is
such a term (`catalog_search.go`). The substring match scans the documents left
by the other filters; past tens of thousands of products, move search to an
engine with a Thai analyzer (for example Atlas Search `lucene.thai`).
Catalog and admin moderation sub-lists (`support/tickets`, `refund-requests`,
`questions`, `flash-sales`) return `data: {items, meta}`, whereas the eight
paged customer/seller/admin lists (`/orders`, `/seller/orders`,
`/seller/products`, `/support/tickets`, `/refund-requests`, `/admin/users`,
`/admin/products`, `/admin/orders`) keep `data` as the array and place `meta`
beside it (`page`, `limit` default/max 100, `total`, `total_pages`, `has_next`,
`has_previous`).

Business handlers commonly return a `data` envelope and message. Failures use
`error`, `code`, `request_id`, `trace_id`; validation can place a field-message
map in `error`. Unknown internal errors become a generic server error. These
contracts are owned by the handlers and `httpx/response.go`.

## Checkout, payment and recovery contracts

1. Cart checkout accepts an empty selection for the whole cart, legacy
   `product_ids`, or product/variant `lines`. Unselected cart items remain.
   Buy-now creates the purchase directly. Both accept an optional `address_id`;
   without it the default address-book entry is used, then the legacy profile
   address for accounts without a book. With none, checkout returns 422
   `delivery_address_required`. Each order stores an immutable
   `shipping_address` snapshot plus the formatted `delivery_address` string.
   Entries without a phone (converted legacy text) are still accepted.
2. Both operations require a 16-128 character `Idempotency-Key`. A persisted
   checkout fingerprint detects conflicting reuse and supports replay. An
   explicit `address_id` is part of the fingerprint; default-address requests
   keep the earlier fingerprint format so stored receipts still replay.
3. A MongoDB transaction reserves product/variant stock, records reservations
   and movement entries, reserves coupon usage, creates orders grouped by seller,
   and persists the checkout receipt. Cart checkout also saves the remaining cart.
4. Canonical prices/totals/discounts use integer satang. Quote lines resolve
   product/variant prices on the server. A selection can use one seller coupon
   and one platform coupon; the legacy single `coupon_code` cannot be combined
   with the explicit groups.
5. Payment preparation returns a session. Flutter presents Stripe PaymentSheet
   for Stripe or explicitly confirms through the mock endpoint. Presentation
   success alone does not mark orders paid.
6. Verified provider events reconcile orders, coupons, stock and sales. Durable
   event receipts prevent repeated application. Reservation commit has zero
   stock delta because available stock was reduced at reservation time.
7. Failed, expired or customer-cancelled unpaid holds release stock through one
   path (`POST /orders/{id}/cancel` cancels the whole checkout). Cancel and
   expiry first cancel the provider intent; one that is processing or paid
   can defer release. An in-progress result triggers a provider lookup so the API can recover a missing webhook. `POST /orders/{id}/payment` returns
   the existing session to pay again. `expires_at` drives business
   recovery; only terminal records receive `purge_at` for TTL audit cleanup.
8. Seller fulfillment permits `paid -> processing -> shipped -> delivered`;
   shipment requires carrier and tracking number. Customer notifications are
   written with the fulfillment transaction.
9. Admin refund approval submits an idempotent provider request and waits in
   `approved_pending_provider`. A verified provider outcome/reconciliation marks
   completion or provider failure; clicking approval is not final settlement.

The composition root starts notification fanout, reservation expiry,
restock-alert, low-stock, review-reminder and planned-product sweeps, order email, sales projection, refund reconciliation and startup media-backfill workers according to [process role](concepts/process-roles.md),
plus a push-delivery worker when `PUSH_PROVIDER` is configured (`log` or `fcm`)
and a parcel-tracking worker when `PARCEL_TRACKER` is (`fake`, development only).
Fanout uses a durable outbox for follower (new products, shop news) and wishlist events. The [worker list](../backend/internal/app/application.go) also includes payout backfill, chat and conditional email queue work.
Refund reconciliation leases due requests, checks immutable provider identity,
reconciles transactionally and backs off failed lookups. Admin recheck schedules
a lookup rather than submitting another refund. There is no separate queue
service in the root Compose definition.

## Persistence and migration history

The owning source is
[`migrate.go`](../backend/internal/adapter/mongodb/db/migrate.go) and the
[`MongoDB repositories`](../backend/internal/adapter/mongodb/repository/).
Startup applies the ordered ledger and records versions in `schema_migrations`.
The source currently declares versions **1-46**; this inventory does not assert
which versions an arbitrary running database has applied.

| Collections | Stored responsibility |
| --- | --- |
| `users`, `refresh_tokens` | Accounts, approval/ban state, embedded address book, email verification, privacy-policy and marketing consents, deletion marker and hashed refresh records |
| `two_factor`, `review_votes`, `product_imports` | Administrator second-step enrollment, unique helpful votes and per-shop import coordination |
| `conversations`, `chat_messages`, `content_reports` | Private threads, message history and moderation cases |
| `return_requests`, `seller_ledger`, `seller_balances`, `seller_payouts`, `seller_payout_accounts` | Return history, seller earnings, payout serialization and private settlement records |
| `account_codes` | Emailed one-time code HMACs with attempt counts and expiry |
| `products`, `product_sales_projection_events` | Catalog/variants/counters and sales projection deduplication |
| Media storage (S3 bucket or local `/media`) | Uploaded product and profile images, `<hash>.jpg` plus `-thumb.jpg`; documents keep references only |
| `carts`, `checkout_requests`, `orders` | Cart lines, durable checkout/idempotency/payment state and seller-grouped orders |
| `stock_reservations`, `inventory_movements` | Stock hold lifecycle and immutable reserve/release/commit history |
| `payment_webhook_events` | Durable provider event receipts |
| `wishlists`, `recently_viewed`, `reviews`, `restock_alerts`, `product_questions` | Customer engagement, delivered-purchase reviews, sold-out restock subscriptions and public product Q&A |
| `seller_profiles`, `seller_follows`, `seller_follow_rewards` | Public shop projection, per-shop shipping rates, follow preferences and reward deduplication |
| `coupons`, `coupon_redemptions`, `coupon_user_counters` | Promotion definitions, reserved/redeemed/released usage and per-user counters |
| `flash_sales`, `flash_sale_claims`, `flash_sale_customers` | Scheduled/running percentage sales, per-checkout unit claims and per-customer allowances |
| `notifications`, `notification_outbox`, `push_tokens`, `notification_preferences` | Customer inbox with push claim state, durable follower delivery work, registered device tokens and per-category push preferences |
| `support_tickets`, `refund_requests`, `admin_audit_logs` | Customer service, refund/provider/recovery state and admin mutation audit |
| `stock_alerts`, `quick_replies`, `chat_auto_replies`, `shop_sections`, `product_categories` | Low-stock limits, a shop's saved chat answers, what it answers while it is away, how it arranges its page and the category list |
| `shop_staff`, `shop_staff_activity`, `shop_news`, `coupon_wallet` | Who works for a shop and what they did, news to followers, saved vouchers |
| `schema_migrations`, `product_quarantine` | Migration ledger and invalid historical product-price quarantine |

| Versions | Implemented migration purpose |
| --- | --- |
| 1-3 | Core indexes, canonical money/checkout idempotency, payment references |
| 4-5 | Growth/catalog indexes, seller storefronts/follows |
| 6-8 | Coupon ownership/reservations/stacking, storefront trust, follow rewards and fanout |
| 9-11 | Admin audit/attribution, price quarantine, query indexes and schema validation |
| 12-13 | Stock reservations, payment event idempotency, checkout visibility and movement ledger |
| 14-16 | Provider refunds, leased reconciliation, optimized refund claim index |
| 17 | Convert each legacy free-text `address` into the first default address-book entry (idempotent) |
| 18 | `account_codes`: unique (user_id, purpose) and TTL on `expires_at` |
| 19 | `restock_alerts`: unique subscriber, waiting-alert sweep and seller demand |
| 20 | `product_questions`: product list, seller inbox (unanswered first) and per-customer open count |
| 21 | `flash_sales` (product window, seller, running), `flash_sale_claims` (per checkout) and unique `flash_sale_customers` allowances |
| 22 | `notifications` partial pending-push index, unique `push_tokens`, and per-user `notification_preferences` |
| 23 | `seller_ledger` (unique order and kind, by seller), `seller_balances` lock, `seller_payouts`, unique `seller_payout_accounts` |
| 24 | `wishlists (product_id, user_id)` for the wishlist-deal fanout; backfills `wishlist_deals: true` in stored `notification_preferences` |
| 25 | Sales report indexes: `orders (payment_status, paid_at)` and `(status, cancelled_at)`, `seller_ledger (kind, created_at)`, `refund_requests (status, completed_at)` |
| 26 | `content_reports`: unique `(target_type, target_id, reporter_id)`, `(status, created_at)` queue, `(reporter_id, created_at)` for export and erasure |
| 27 | `conversations`: unique `(customer_id, seller_id)`, each side's inbox by `last_message_at`; `chat_messages`: `(conversation_id, _id)` for paging |
| 28–29 | Return requests, unique order constraint and administrator queue indexes |
| 30 | Inventory validation admits restocked movements |
| 31 | Catalog and sales query indexes |
| 32 | Pending product sales projection work |
| 33 | Recommendation queries for products purchased together |
| 34 | Shipped parcel tracking work |
| 35 | Seller ownership on reviews for reply management |
| 36 | Search suggestion indexes |
| 37 | Order email delivery work |
| 38 | Helpful vote uniqueness and review ordering |
| 39 | `stock_alerts`: low-stock limits per product |
| 40 | Hidden products |
| 41 | `shop_staff` and `shop_staff_activity`: staff invitations, permissions and the 90-day log |
| 42 | Review reminder work; backfills its preference |
| 43 | Products planned to go on sale |
| 44 | `coupon_wallet`: saved vouchers, removed 30 days after they end |
| 45 | `shop_news`; backfills its preference |
| 46 | Removes support requests of accounts deleted before deletion covered them |

See the [ordered migration registry](../backend/internal/adapter/mongodb/db/migrate.go) and [startup coordination](concepts/migrations.md). Personal export format 30 is an independent [data contract](../backend/internal/domain/model/data_export.go).

Important invariants include unique provider receipts, one movement per
`(reservation_id, type)`, and unique provider/refund association. The v16 claim
index orders `(status, next_reconcile_at, _id, reconcile_lease_until)` to support
the recovery worker's deterministic due-time ordering. Replica-set transactions
are required for transactional commerce workflows.

## Configuration and operational limits

Backend defaults and production checks live in
[`config.go`](../backend/internal/platform/config/config.go). Default values
include 15-minute access tokens/checkout holds, 720-hour refresh/reservation
retention, a 15-second reservation sweep, 2160-hour payment-event retention, and
15-second refund reconciliation with a 60-second lease. These are overridable
configuration defaults, not measurements of a running service.

Production checks reject demo seeding/mock payments and require a strong JWT
secret, Stripe credentials/webhook secret, trace endpoint, SMTP email
(`EMAIL_PROVIDER=smtp`, `SMTP_HOST`, a real `EMAIL_FROM`; the development `log`
provider would put live codes in logs), real HTTPS marketplace and CORS origins,
and Android/Apple association identities. Firebase activation,
signing and release identities require deployment configuration. Normal API port
is 8080, host MongoDB port 27018, backend integration MongoDB port 27019, and
shared client E2E API port 18080. See the README for Compose versus host Mongo URI.

Sellers supply tracking details. The optional development tracker follows Demo Express. Order updates use polling, chat uses SSE, and notifications
are persisted in-app records with opt-in FCM/log push delivery. SMTP
account-code email is verified against Mailpit in E2E (external SMTP provider
delivery remains unverified), and FCM push delivery is verified against an
in-process HTTP test server and the `log` provider in MongoDB integration (live
FCM delivery on physical devices remains unverified). Carrier webhooks,
WebSockets, external Stripe execution and activated production Firebase remain
outside local verification.

## Verification sources and maintenance

| Source | What it checks or configures |
| --- | --- |
| `backend/internal/architecture/architecture_test.go` | Dependency direction, no domain BSON tags, no legacy root packages |
| Backend use-case/handler/repository tests | Business rules and adapter contracts using package fixtures/doubles |
| `backend/internal/app/application_integration_test.go` | Production router with MongoDB; auth, commerce, audit/pagination, overselling, restart recovery, index plans and atomic refund claims |
| `backend/scripts/test-integration.ps1` | Disposable MongoDB runner; tagged integration tests; external Stripe cases require their test configuration |
| `frontend/test/architecture/feature_layer_boundary_test.dart` | Flutter domain/data imports and feature folder boundaries |
| `frontend/test/` | Providers, models, routes, session/settings, responsive layouts and widget behavior |
| `frontend/integration_test/customer_journey_test.dart` | Deterministic shopping flow with overridden repositories/payment presenter |
| `frontend/integration_test/real_backend_auth_test.dart` | Native auth against an actual API |
| `frontend/integration_test/real_backend_shopping_test.dart` | Disposable-backend shopping and persisted state; host screenshot driver in `test_driver/` |
| `web_dashboard/tools/check-architecture.mjs` | Angular relative-import boundaries and OnPush convention |
| Angular colocated `.spec.ts` and `e2e/` | Unit coverage, intercepted browser smoke and opt-in real-backend admin journey |

The backend workflow configures format/vet/build, vulnerability scan, race and
coverage tests, MongoDB integration and blocking golangci-lint v2. Flutter CI configures
package-root `dart analyze`, runner contract checks, unit/widget/deterministic
journeys, and API 35 English auth followed by Thai shopping at 200% font scale.
Its Bash runner restores emulator settings; the workflow captures backend logs,
cleans its fixture and uploads Android evidence even after failure.
Angular CI configures audit, architecture/types/coverage/build, Chromium smoke
and a disposable-backend journey. Workflow presence is not a successful CI run.
The local Android shopping/native-font record is
[documented separately](android-shopping-verification.md).

For documentation changes, verify local links, referenced source paths, routes
and Markdown diffs. Re-run application suites when behavior changes; retain
dates and limitations on prior test evidence. When adding a feature, update its
owning layer guide, this inventory, and OpenAPI if its API changes. Keep setup
commands in the README and operational procedures in their focused runbooks.

### Checks performed during this documentation review

On 2026-11-07, the following checks passed against the current local checkout:

| Check | Result |
| --- | --- |
| Local Markdown targets/heading anchors and fence balance | Four edited/new documents; 51 local links checked |
| Route inventory against `registerRoutes` | All 94 registered method/path entries have their paths represented above |
| `go test ./internal/architecture` from `backend/` | Passed |
| `flutter test test/architecture/feature_layer_boundary_test.dart --reporter expanded` from `frontend/` | Two tests passed |
| `npm run check:architecture` from `web_dashboard/` | Passed for 31 source files |
| `git diff --check` | Passed |

No application behavior was changed and no new tests were added. Full business
unit suites, MongoDB integration, native shopping, browser journeys, provider
calls and deployment were not rerun for this documentation update. Existing
local implementation/documentation edits were preserved; no commit or remote
operation was performed.
