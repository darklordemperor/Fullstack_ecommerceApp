# Project Agent Guide

Current project guide: [docs/project-overview.md](docs/project-overview.md).
Detailed implementation map: [docs/feature-map.md](docs/feature-map.md).
Short guides with source excerpts: [docs/concepts.md](docs/concepts.md); after code
changes run `node docs/refresh-excerpts.mjs --write`, which names the ones to reread.
Last source/status review: **2026-12-11**.

Use the shared instructions in `D:/agent-context-vault/AGENTS.md` and
`D:/agent-context-vault/context/CODING_STANDARDS.md` on this Windows machine.
Read applicable skills before changing their code areas.
This document describes the current repository; old flat Flutter folders,
`/api` URLs, and Go 1.23 descriptions are superseded.

## Purpose and applications

This is a multi-seller commerce marketplace with three application roots:

- `backend/`: Go/Gin API, MongoDB replica-set persistence, payment/refund adapters,
  inventory reservations, recovery workers, and operational controls.
- `frontend/`: localized EN/TH Flutter shopping app, seller tools, Flutter admin UI.
- `web_dashboard/`: Angular admin control plane and role-scoped seller inventory ledger.

The backend module declares Go 1.26.10 and selects go1.26.12.
Inspect manifests and lockfiles for dependency versions rather than guessing them.

## Ownership and dependency rules

Backend ownership is
`cmd/api -> internal/app -> adapters/application/domain`, with concrete wiring in
`internal/app/application.go` and lifecycle in `internal/app/app.go`.

- Domain: storage-neutral IDs/entities, errors, ports; no Gin/MongoDB/BSON concerns.
- Application: business workflows depend on domain and the standard library.
- Adapters: HTTP delivery, MongoDB persistence, payment/refund providers.
- Platform: config, logging, tracing, metrics.
- `internal/architecture` tests enforce dependency direction.
- Changes to endpoints require validation, tests, and `api/openapi.yaml` updates.

Flutter uses `lib/features/<feature>/{data,domain,presentation}`:

- `domain/entities`, `domain/repositories`, and optional `domain/usecases` hold
  feature contracts. `data/repositories` implements HTTP access.
- `presentation/providers`, `screens`, and `widgets` own feature state/UI.
- Every page is a typed route (`core/router/marketplace_routes.dart`);
  navigate with route classes, never location strings.
- All providers use Riverpod annotations/code generation. Keep `.g.dart` outputs
  with their source; typed marketplace routes also have generated output.
- HTTP uses the shared Dio and `apiPayload<T>`; widgets dispatch provider actions.
- Secure storage holds auth tokens; session state drives router redirects.
- Shared infrastructure, telemetry, theme, settings, session and routing live in
  `lib/core`; translations and generated localizations live in `lib/l10n`.
- Read the active Flutter skill and run package-root `dart analyze` after Dart
  changes. Keep strict analysis and architecture tests intact.

Angular uses `features/{auth,admin,seller}/{domain,data-access,application,presentation}`:

- Core owns token storage, runtime API configuration and HTTP concerns.
- Signal stores coordinate features; standalone OnPush components render them.
- Root `app.ts` composes feature surfaces; do not couple feature internals.
- Run `npm run check:architecture` and keep colocated tests with source.

Keep client capabilities explicit in documentation: Flutter admin has users,
products, orders and the moderation tabs (support, refunds, questions, reports,
flash sales); Angular also owns monitoring, coupons, audit log, reservation
issues, the returns overview, the Sales dashboard, admin creation and admin access changes
(`admin_manager` only, password plus reason, never your own; its Operations tab has the
report queue too). Admin support/refund lists answer `data: {items, meta}`
(read with `apiNestedPagedList`), unlike the other paged lists. Angular's
seller UI exposes inventory movements, while Flutter owns seller product,
fulfillment, analytics, coupon and storefront management. Public API catalog
access does not make Flutter `/home` public: its anonymous route exceptions are
product and seller detail links, and shared wishlists.

## Contracts that must survive changes

- Business API prefix is `/api/v1`. Operational health/metrics and public landing/
  association routes live outside it.
- Errors carry `error`, `code`, `request_id`, and `trace_id`; validation errors may
  contain a field-message map. Preserve client envelope handling.
- Seller access requires role plus approval. Admin creation additionally requires
  `admin_manager`. Public marketplace links are an intentional Flutter routing exception.
- Checkout creates durable pending orders and transactional stock reservations.
  Do not replace checkout with a cart-clear operation.
- Repeating a checkout with its `Idempotency-Key` never orders twice: a paid one
  comes back with `payment.status` `paid` (even after its reservation time), a
  cancelled or expired one is 409 `checkout_closed`, and only then does the app
  send a new key.
- Two-step sign-in is optional per administrator (`/users/me/two-factor`,
  collection `two_factor`, no migration). After a right password, login answers
  401 `two_factor_required` until `two_factor_code` comes along; a code works
  once, 10 tries per 15 minutes. Keys are encrypted with a key derived from
  `JWT_SECRET`: changing it leaves only the recovery codes, or a reset by an
  `admin_manager` (password and reason, audited). Never log or export any of it.
- Signed-in devices (`GET`, `DELETE /users/me/sessions`, `DELETE
  /users/me/sessions/{id}`): a session is one sign-in; its id, device name and
  start pass from each refresh token to the next, and the access token names
  it (`sid`). Signing a device out deletes its refresh tokens (a revoked one
  would count as stolen and end every session), deletes its push devices and
  puts the id on the user's `ended_sessions`, which the auth middleware
  checks, so it works at once. The name is the phone model the app sends
  (`X-Device-Name`, on requests that start a session only) or the browser
  from the user agent; never store the IP address. In the export (format 15).
- Changing the email address (`POST /users/me/email/change`, `/confirm`): the
  password and a code mailed to the new address (`new_email`, never `email`: the
  limit on emailed codes would count per address and leave password guesses
  unlimited). The address changes only on confirming, counts as verified, and
  drops pending codes; sessions stay. The old address, if verified, is told by
  the order email worker through the notification's `email_to`, which is never
  in the API and is removed once the mail is done. A staff invitation keeps the
  address it was sent to.
- New sign-in notices: a password sign-in on a device name the account does
  not know (`known_devices` on the user, at most 20, export format 16) writes
  a `new_sign_in` notification, never pushed, and mails it to a verified
  address through the order email worker, whatever the order email switch
  says. The first device is no news, and a failed notice never blocks the
  sign-in. The device chose its name: pass it through `PlainDeviceName`, so
  that no message carries its link.
- Payment success comes from verified provider events, not a client callback.
  When a payment's webhook never arrives, expiry, cancel and pay-again ask the
  provider for it (`FindPayment`) and settle it with the webhook's own checks.
  Production rejects the development mock provider.
- A payment's transaction never writes the product: it records the sale
  (`product_sales_projection_events`, `pending`), and a worker adds it to
  `sold_count` within seconds. Writing it at payment made customers of one
  popular product restart each other's payments. Migration v32. Checkouts of
  the same product also take turns inside one API process (`productTurns`);
  that only avoids retries, the transaction still decides about stock. The
  turn passes on once the checkout is committed (`WithinTransactionThen`);
  the customer's answer still waits until it is stored by a majority.
- Preserve idempotency keys, webhook receipts, reservation release semantics,
  inventory-ledger writes, and leased refund reconciliation.
- Orders keep an immutable `shipping_address` snapshot; an explicit checkout
  `address_id` is part of the idempotency fingerprint. The user's legacy
  `address` field mirrors the default address-book entry for older clients.
- A note to the shop (`notes` per `seller_id` in checkout, `note` when buying now;
  300 characters, 400 `invalid_order_note`) is stored on one line as the order's
  `customer_note` and is part of the idempotency fingerprint. The shop sees it on
  the order, the packing slip and the order file; erasure removes it.
- A password change deletes (does not revoke) the user's refresh tokens so
  reuse detection cannot sign out the device that changed it.
- `POST /auth/password/forgot` answers 202 for every well-formed email; never
  let its response reveal whether an account exists. Emailed codes are stored
  only as HMACs; attempts are claimed atomically before comparing.
- Seller applications require a verified email (403 `email_not_verified`).
  Production rejects the `log` email provider, which would log live codes.
- `DELETE /users/me` erases a customer in one transaction and keeps orders and
  reviews as "Deleted user"; it is refused for open orders or refunds, sellers
  (support offboarding) and admins. Deleted accounts get 401 on every token.
- Registration requires accepting the current privacy policy version; bump
  backend `model.PrivacyPolicyVersion`, Flutter `privacyPolicyVersion` and the
  policy text together (and the two load tests' constant). The policy names
  what suggestions, emails and pushes use: change it when they change.
  Marketing consent stays optional and off by default.
  `GET /users/me/export` must never include password hashes, tokens or codes.
  Seeded demo accounts carry the same consents (backfilled when missing).
- `SEED_DEMO_CATALOG` (dev only, needs `SEED_DEMO_DATA` and mock payments)
  builds the demo store through the use cases, never by writing documents, so
  reservations, ledger, coupons and payments stay consistent. It runs only
  while the demo seller has no products. Integration servers and the Android
  E2E fixture keep it off: they rely on an empty catalog.
- A transaction's statements are never cut off when the caller goes away
  (`untilCancelled` in `repository/transaction.go`): the abort could reach MongoDB
  before the first statement, whose locks then stayed for 60 seconds. Cancelling is
  checked before and after the work instead.
- Coupon reservation must not upsert with `$expr` in the filter (MongoDB
  rejects it): the per-user counter is created, then conditionally incremented.
- Voucher wallet (`/users/me/vouchers`, collection `coupon_wallet`, migration
  v44): a customer saves public shop vouchers (at most 50, 409
  `voucher_wallet_full`; any other coupon is 404); rewards for following a shop
  are listed with them and stay. `POST /promotions/suggestion` names the one
  that takes the most off, with the quote's own rules (`couponIsRunning`,
  `couponDiscount`), and only suggests: applying it goes through the quote and
  checkout. Entries go 30 days after the voucher's end (TTL). In the export
  (format 19) and erased with the account.
- Wishlist deals: cutting a product's regular price by at least 5% (in the
  product update's transaction) and creating a flash sale (delivered at its
  start) queue outbox events that the fanout worker sends to the product's
  wishlisters, not shop followers. Delivery re-checks the seller account
  (approved, not banned; shop profiles are created lazily), the price still
  being down, or the sale still running. One price-drop alert per product,
  customer and day (dedupe key with the date). Push follows the
  `wishlist_deals` preference (default on; optional in the PUT so older apps
  keep it; migration v24 backfills it); export format 7.
- Back-in-stock alerts (`/products/{id}/restock-alert`) are per product and
  only for sold-out products (409 `product_in_stock`). A worker
  (`RESTOCK_ALERT_SWEEP_SECONDS`) finds waiting alerts whose product has stock
  again, whatever restored it, writes one `back_in_stock` notification with a
  per-cycle dedupe key, then marks the alert notified. Sellers read demand at
  `/seller/restock-demand`. Alerts are personal data: in the export (format 2)
  and erased with the account.
- Low-stock alerts (`PUT`, `DELETE /seller/products/{id}/stock-alert`, `GET
  /seller/stock-alerts`; collection `stock_alerts`, migration v39): a limit of
  1-9999 per product, each active variant on its own. A worker (same interval
  as back-in-stock alerts) compares the lines at or below the limit with the
  ones it reported, sends the seller one `low_stock` notification for new
  ones (pushed under stock alerts) and reports a line again only after it was
  above the limit. The limit is never stored on the product: that is public,
  and checkouts write it.
- Review photos: a customer with a delivered purchase uploads up to 3 per
  review (`POST /products/{id}/reviews/photos`, else 403) and attaches the
  returned URLs on save; the API accepts only its own `images/review/` URLs
  (400 `invalid_review_photo`). Account erasure clears them from the reviews
  and then deletes files no other review shows (`ImageStore.Delete`, best
  effort); the export (format 6) includes them. Admins remove a single
  photo from the report queue (below).
- Seller replies to reviews: one public reply per review (2-1000 characters,
  400 `invalid_review_reply`), only by the product's seller
  (`/seller/reviews`; another shop's review is 404), who can change or remove
  it. Only the first reply notifies the customer (`review_reply`, pushed under
  `questions`). A review keeps its reply when the customer edits it. A report
  of the review covers the reply; admins can remove the reply alone (audited,
  the seller gets `content_removed` with `data.removed` `review_reply`).
  Migration v35 stores `seller_id` on reviews.
- "Helpful" votes (`PUT`, `DELETE /reviews/{id}/helpful`): one per account and
  review, never by its author or the shop that sells the product (403
  `own_review_vote`). `helpful_count` on the review changes in the same
  transaction as the vote, and the votes go with the review or the account.
  The public list is the same for everyone, so a user's own votes come from
  `GET /products/{id}/reviews/helpful`. Export format 12, migration v38.
- Buy again (`POST /orders/{id}/buy-again`) puts a past order's products into
  the cart in one write, at today's price and up to the stock left (units
  already in the cart count). What is missing is reported per line
  (`unavailable`, `sold_out`, `fewer_left`), never refused.
- Save for later (`POST /cart/save-for-later`, `/cart/move-to-cart`, `DELETE
  /cart/saved/{product_id}`): `saved_items` live in the cart document, so a
  line moves in one write. At most 50 (409 `saved_items_full`); they hold no
  stock and are never checked out. `GET /cart` refreshes their price and
  stock (0 = cannot be bought now); a sold-out or switched-off variant must
  never make reading the cart fail. The cart is in the export (format 13).
- Cart writes go through `changeCart` (`usecase/cart_change.go`): it changes the
  latest cart and `CartRepository.Save` refuses one that was changed since it
  was read (`version`, not in the API), so the change starts over; after 12
  tries 409 `conflict`. Never write a cart outside it or a checkout's
  transaction, and never while reading: two devices would undo each other.
  Read the products of all lines in one query (`loadCart`), not one by one.
- Shop holiday (`PUT`/`DELETE /seller/holiday`): `holiday_until` is the Bangkok
  day the shop takes orders again (tomorrow to 90 days ahead, 400
  `invalid_shop_holiday`), with an optional message of 200 characters. The shop
  and its products stay visible and can go into a cart; checkout and buy now
  answer 409 `shop_on_holiday`, read with the shipping rates inside the
  checkout transaction. Placed orders can still be paid. A holiday that is
  over is never returned (dropped when a profile is read), so no job ends it.
- Small answers: `view=card` on product lists and `GET /orders` leaves out what
  only the product or order page shows (`model.ProductCards`, `OrderCards`).
  Field names stay those of the full answer, and a request without it gets the
  full one (older apps). A field a card shows must be added to the card model.
  `GET /users/me/badges` counts for the tab bar, so the start reads neither the
  cart nor the notifications. `response_size_integration_test.go` holds the
  size limits: raise one only on purpose.
- Unchanged answers: public reads and `GET /orders`, `/orders/{id}` carry an
  ETag; the app sends the one of its kept answer and a 304 gives that answer
  back (`OfflineInterceptor`). An account's answers are never kept on the server.
- Background refreshes use `ShownTimer` (`core/lifecycle`): it waits while the
  app is in the background or no visible page shows the provider. An open chat
  stops listening in the background, because reading marks messages read.
- Reading offline (`core/network/offline_*.dart`): the last answers of the
  catalog, product, order and own-account requests are kept in the app's cache
  folder and shown when the API cannot be reached, with a banner; buying is
  switched off until it answers. `OfflineInterceptor` lists the paths: never
  add payments, codes or tokens. The answers belong to the account: every
  sign-out and sign-in clears them. No connection, or a 5xx, never ends a
  session; only a refusal does.
- Comparing products (`/compare`, app only): at most 4 ids, kept in memory and
  forgotten at sign-out. Nothing is sent to the server but the product reads.
- Search suggestions (`GET /products/suggestions?q=`, public, cached): up to 6
  products and 3 shops whose name contains the text literally (2-60
  characters, Thai included), names starting with it first, then the most
  popular. The app asks after a 300 ms pause and matches categories itself, by
  their English and Thai names. Recent searches (8) stay on the device and are
  forgotten at sign-out; never send them to the server. Migration v36.
- Shared wishlist (`GET`, `PUT`, `DELETE /users/me/wishlist-share`; public `GET
  /wishlists/{code}` and share page `/wishlists/{code}`; app `/wishlists/:code`;
  collection `wishlist_shares`, one per customer, migration v53): off until the customer
  makes the link. Anyone with it sees product cards, never whose they are. The code is a
  random secret: never cache the answers, and keep it out of logs, traces and telemetry.
  Switching it off ends the link for good; the next one has another code. The export
  (format 29) says since when, not the code; erased with the account.
- Recommendations use only our own database. `/products/{id}/related` (public,
  cached, the same for everyone) lists what was paid for in the same checkouts
  during the last year, and similar products by category and price;
  `/recommendations` (signed in) starts from the user's viewed and wishlisted
  products. "Bought together" needs at least 2 customers
  (`togetherCustomers`): do not lower it, one person's basket would show.
  Read the products through `FlashSaleProducts`; never suggest sold-out
  products or the user's own (the app hides own ones in the public list).
  Migration v33.
- Parcel tracking (`PARCEL_TRACKER`: `none`, or `fake` for development, which
  production rejects) goes through the `ParcelTracker` port; a real carrier is
  a new adapter in `adapter/parcel`. A worker claims shipped orders of the
  tracker's carriers (the fake's is "Demo Express"; migration v34), keeps the
  steps in `parcel_events` and delivers through
  `OrderUsecase.UpdateFulfillment`, never by writing the order, so the seller
  ledger and notification stay the same. Other carriers stay manual, and
  return and exchange parcels are not followed.
- Product files (`POST /seller/products/import`, Flutter `/seller/import`): a
  CSV of at most 200 rows. The app always sends `dry_run` first and shows the
  result. Rows with a refused cell are never added; the others go in one
  transaction, under a per-shop lock (`product_imports`), and a name the shop
  already uses is refused, so a file sent twice adds nothing twice. Followers
  get one notification per file. No photos or variants. The category
  is one of the shop's, by code or by its English or Thai name.
- Product categories (`GET /categories`, `PUT /admin/categories`, Angular
  Products tab): one list, saved whole with the version it was read at (409
  `categories_changed`). Products store a category's `code`, which never
  changes: a rename touches no product. A category that a product uses cannot
  be removed (409 `category_in_use`). The defaults in
  `model.DefaultProductCategories` and Flutter's `ProductCategory.initial`
  stay equal. The product API itself still accepts any category text.
- Home page banners (public, cached `GET /banners`; `GET`, `PUT /admin/banners`, `POST
  /admin/banners/image`, Angular Products tab; collection `home_banners`, one document):
  at most 10, saved whole with the version read (409 `banners_changed`), audited. EN and
  TH title required, optional text, picture and start/end. A banner opens a product,
  shop or category, never another site. What shows is decided when it is read, and a
  banner whose product is hidden is left out. Pictures no banner uses are deleted.
  `POST /banners/views` (signed in) adds to a banner's totals, which only admins see
  (`home_banner_totals`: the banner's `id`, `shown`, `tapped`). Never store or log who saw
  or tapped one: the privacy policy does not name it. A new banner gets a new id, and
  removing a banner removes its totals.
- Shop staff (`/seller/staff`, `/users/me/shop-staff`, migration v41): an owner
  invites an email address with permissions (`products`, `orders`,
  `customers`); an account with that confirmed address accepts, one shop per
  account, never a seller or admin. `middleware.ShopAccess` then runs the
  request as the shop (`user_id` is the owner, `actor_id` the person). Staff
  reach only the routes in `middleware.StaffRoutes`; a new seller route is
  owner only until it is added there, and one that changes something needs an
  action name for the staff log (`shop_staff_activity`, 90 days). Payouts,
  figures, coupons, flash sales, the profile and staff stay with the owner.
  An invitation's answer never tells whether the address has an account. In
  the export (format 18); erasure takes the name out of the log.
- Price and stock files (`GET /seller/products/export`, `POST
  /seller/products/update-file`, Flutter `/seller/update-products`): the seller
  edits the downloaded CSV (at most 1,000 products and variants); `dry_run`
  shows every change first. Only `product_id`, `variant_id`, `price`, `stock`
  and `stock_before` are read. A stock number counts only when it differs from
  `stock_before`, and is refused (`stock_changed`) when units moved since the
  download: never overwrite the stock blindly, it would undo sales. One
  transaction under the per-shop import lock; price drops alert wishlisters as
  usual. Names are guarded against spreadsheet formulas.
- Review reminders: a delivery marks the order `review_reminder: waiting`
  (migration v42); a worker decides it once, `REVIEW_REMINDER_DELAY_MINUTES`
  (three days) later: one `review_reminder` notification about its products
  that are still sold and not reviewed, none after a refund. The
  `review_reminders` preference (default on, optional in the PUT) switches the
  notification itself off, not only its push. Orders delivered before v42 are
  never reminded about.
- Cart reminders: every stored change of a cart with items marks it `reminder:
  waiting` (`CartRepository.Save`, migration v47); a worker decides it once,
  `CART_REMINDER_DELAY_MINUTES` (three days) after the last change: one
  `cart_reminder` about what can still be bought (in stock, not hidden, shop not
  on holiday), which opens the cart. Saved-for-later lines never count. Deciding
  must not touch `updated_at` or `version`. The `cart_reminders` preference
  (default on, optional in the PUT) switches the notification itself off. Carts
  left before v47 wait until they change. Export format 22.
- Expiry reminders (`expiry_reminder_usecase.go`, migration v50): `points_expiring` two
  weeks before points expire, naming all that go within 30 days, and
  `vouchers_expiring` two days before saved vouchers end (only usable ones, saved at
  least a day before). What was named is marked `reminded`, so each is named once.
  The `expiry_reminders` preference (default on, optional in the PUT) switches the
  notification itself off. Export format 27.
- Order emails (paid, shipped, delivered, refund completed): the notification
  stored with the order's change also carries `email_state`, and a worker
  (`ORDER_EMAIL_SWEEP_SECONDS`) mails it through `EmailSender`; never send one
  from a request. Only to a verified address, while `order_emails` is on
  (default on, optional in the PUT, export format 11) and for at most a day.
  They use the language the order was placed in (`Accept-Language`, which the
  app sends; both languages when missing) and never carry the address. A crash
  right after sending can repeat one. Migration v37.
- Variant photos: a variant's `image` is one of the product's own `images`
  (else 400), and its cart and order lines show it. A request without the field
  keeps the photo (older apps), an empty text takes it off.
- Hidden products (`PUT`, `DELETE /seller/products/{id}/hidden`): `hidden` is
  stored only when true (migration v40). `FlashSaleProducts` treats a hidden
  product as missing, so every shopper read must go through it; reserving
  stock checks the flag again. The seller reads their own at `GET
  /seller/products/{id}`. Placed orders, reviews, the shop's rating and sales
  figures keep counting it, and alerts about it are not sent. Catalog totals
  subtract the hidden ones instead of filtering, so the count keeps its index.
- Several products at once (`POST /seller/products/change`, staff with `products` too;
  Flutter `/seller/change-products`): up to 100 products hidden, shown or moved to a
  category of the list (400 `invalid_product_change`), all or none (404 when one is not
  the shop's). Products that are that way already are not written, so a planned one
  keeps its plan; showing announces new ones as `Show` does.
- Scheduled products: `publish_at` (future, at most 90 days, 400
  `invalid_publish_time`) on a new product or in `PUT
  /seller/products/{id}/hidden` keeps it `hidden` until a worker shows it
  (`usecase/product_schedule_usecase.go`, migration v43). Never show it by
  comparing times when reading. Followers hear about a product once, when it
  first goes on sale (the outbox event key is per product). Hiding it without a
  time drops the plan; an edit ignores the field.
- Shop page sections (`GET`, `PUT /seller/shop-sections`, staff with `products` too;
  public `GET /sellers/{seller}/sections`; collection `shop_sections`, one document
  per seller): at most 10 featured products and 10 named sections of 30, saved whole.
  Shoppers' cards come from `FlashSaleProducts`; hidden products and empty sections
  are left out there, and ids of deleted products when the shop reads its own.
  Export format 24.
- Specifications and size table (`specifications`, `size_table` on a product; 400
  `invalid_product_details`): at most 20 facts with different names, and 2-8 titled
  columns with up to 30 sizes. An edit without the fields keeps them (older apps),
  empty ones take them off. Product cards leave them out; the comparison matches
  facts by name whatever its case.
- Copying a product (`POST /seller/products/{id}/copy`, optional `name`): the copy is
  hidden, has no stock, new variant ids and no reviews or sales. A product that was
  never on sale is stored `unannounced` (also a scheduled one), and its followers
  hear about it when it is first shown.
- Product questions (`/products/{id}/questions`) are public once asked and
  need sign-in to ask: 10-500 characters (400 `invalid_question`), never on
  your own product (403 `own_product_question`), at most 3 unanswered per
  customer and product (409 `too_many_open_questions`). Only the product's
  seller answers (`/seller/questions`; another seller's question is 404).
  Admin deletion is audited. Erasure keeps questions as "Deleted user" like
  reviews; the export (format 3) includes the customer's questions.
- Chat (`/conversations`, shops at `/seller/conversations`) is private,
  one conversation per customer and shop, started only by the customer
  (never with their own shop, 403 `own_shop_chat`; unknown or unapproved
  shop 404), 1-1000 characters (400 `invalid_chat_message`), with an
  optional product of that shop on a message. Only the two participants can
  read or write (others 404); reading the newest page marks it read. A
  `chat_message` notification goes out when the recipient's unread count
  goes from zero (one per unread burst, `data.from` and `data.side` for the
  app), pushed under the `questions` preference. Writes share the per-user
  action limit (own `chat` bucket). An open chat follows
  `GET /conversations/{id}/events` (Server-Sent Events, participants only):
  a contentless `changed` event after each message, block or removal makes
  the app re-read the newest page. One account holds at most 5 open streams
  (429 `rate_limited`), across instances when Redis is configured: each
  stream is a lease in a per-account sorted set that expires a minute after
  the longest stream, so a dead instance's slots free themselves; if Redis
  fails the instance counts its own. Keep-alive comments every 20 s; the
  server ends streams after 5 minutes and, through a worker, at the start of
  shutdown (they would block draining); the app reconnects with 1-30 s
  backoff and catches up. `CHAT_EVENTS_REDIS_URL` (default
  `RATE_LIMIT_REDIS_URL`) shares events across instances over one pattern
  subscription and holds the stream cap; without it both stay per instance. The customer's chats are in the export
  (format 9) and deleted, both sides, with the account. Migration v27.
  Either participant blocks a conversation (`PUT /conversations/{id}/block`):
  nobody writes in it, starting it again included (403 `chat_blocked`, also
  re-checked inside the write transaction), until the side that blocked
  unblocks it (`DELETE`; the other side gets 403 `chat_blocked`). The
  messages page repeats `blocked_by`, so an open chat sees a block as soon
  as its event arrives. The Account tab badges unread chat messages.
- Chat photos (`POST /conversations/{id}/photos`, multipart `file` and an
  optional `body`): either participant, one per message, sent in one step so
  no file is left without a message. File names are random, never a content
  hash: the links work without signing in, so nobody may guess one. The files
  go with the message (admin removal) or the account; the report queue shows
  the reported message's photo. Export format 17.
- Support photos (`POST /support/tickets/{id}/photos`, customer only, one per
  message, with an optional `body`) use the same private storage and are
  refused once the request is closed. Both admin tools show them. Deleting an
  account deletes its support requests and their photos.
- Automatic chat answer (`GET`, `PUT /seller/chat-auto-reply`, staff with `customers`
  too; collection `chat_auto_replies`, one document per seller): sent after a
  customer's message outside the hours (Bangkok), on the shop's days off and holiday,
  at most once in 12 hours per conversation (`auto_replied_at`, claimed in the
  write). It is a seller message marked `automatic`, but neither the conversation's
  last message nor unread nor a notification: the customer's message must keep
  waiting for a person. Export format 23.
- Quick replies (`GET`, `PUT /seller/quick-replies`): a shop's own list of at
  most 20 short chat answers (1-300 characters), saved whole; one bad text
  refuses the list. The app only inserts them into the message, it never sends
  one by itself. One document per seller id (`quick_replies`), in the
  seller's export (format 14).
- Flash sales take a percentage off one product for a window with limited
  units and a per-customer limit. Shopper-facing reads go through
  `FlashSaleProducts` so catalog, cart, coupon quotes and checkout price the
  same; stock, payment, admin and workers keep the stored product. Checkout
  claims sale units and the customer's allowance in its transaction (409
  `flash_sale_limit`); payment redeems, cancel/expiry/failure release with
  coupons. Sold-out sales revert to the regular price; refunds keep units
  sold. Allowance counters follow the coupon rule (create, then
  conditionally increment) and are erased with the account.
- Quantity discounts (`PUT`, `DELETE /seller/products/{id}/quantity-discount`): one
  per product, `min_quantity` 2-100 units of one line (each variant on its own),
  1-90% off every unit. A flash sale replaces it, they never add up. Every price
  goes through `cartItemPrice(product, variant, quantity)`; the app repeats the
  rounding in `ProductModel.priceNow`. The line keeps `quantity_discount_percent`
  and the regular price, so orders, receipts and returns use the price paid.
  Editing the product keeps the discount (older apps do not know it).
- Bundles (`GET`, `POST /seller/bundles`, `DELETE /seller/bundles/{id}`, public `GET
  /products/{id}/bundles`, collection `product_bundles`, migration v48, owner only):
  2-5 of the shop's products, 1-90% off one unit of each when bought together, at most
  20 per shop (409 `bundle_limit`). `model.ApplyBundles` is the only place that works
  the discount out: whole sets, each unit in one bundle, the highest percentage first,
  never on a line with a flash sale or quantity discount. The line keeps its unit price
  and `bundle_discount_satang` for all its units; every sum goes through
  `CartItem.LineTotalSatang`, so the order's subtotal, vouchers, free shipping,
  commission and returns count what was paid. The cart shows no bundle discount; the
  shipping quote and the voucher quote carry it. Export format 25.
- Loyalty points (`GET /users/me/points`, `points` in checkout and buy now, collections
  `point_lots`, `point_spends`, `point_entries`, `point_accounts`, migration v49): the
  platform pays for them. 1 point per 100 baht paid for products, worth 1 baht, for at
  most half of a checkout's products after other discounts (409 `points_unavailable`),
  gone after a year. Spending is part of `platform_discount_satang` (and
  `points_discount_satang`), so the shop's earnings and refunds stay right. A delivery
  and a completed refund set the order's `points_due_at`; the worker
  (`PointsUsecase.settle`) then brings the order's points to what it is worth now:
  earned only 14 days after delivery (`POINTS_DELAY_MINUTES`, never less in
  production) with no open return or refund, spent ones given
  back by the refunded share, earned ones taken back. What was spent already is owed,
  and the next points pay it first. Never change points outside a transaction that
  called `Lock`. Cancelled, expired and failed checkouts give theirs back
  (`ReleaseCheckout`). Orders delivered before v49 earn nothing. Export format 26.
- Shop news (`GET`, `POST /seller/news`, `DELETE /seller/news/{id}`, public `GET
  /sellers/{seller}/news`, collection `shop_news`, migration v45): the owner sends
  the followers 5-300 characters with an optional product, at most 2 in 7 days
  (409 `shop_news_limit`; removed ones count, so the documents stay with
  `removed_at`). It goes out through the notification outbox; the `shop_news`
  preference (default on, optional in the PUT) switches the notification itself
  off, not only its push. Customers report it (`shop_news` target); removing it,
  by the shop or an admin (audited), also takes it out of the inboxes. Export
  format 21.
- Seller payouts are recorded, never executed: admins transfer off-platform
  and record the reference (`POST /admin/payouts`, audited). The ledger
  books a sale when an order is delivered (items less the shop's own
  discount, minus `PLATFORM_COMMISSION_BPS` rounded half up, plus shipping),
  pending for `PAYOUT_HOLD_DAYS`; a completed refund books the reversal at
  once, so a balance can go negative. Entries are unique per order and kind
  (startup backfill is idempotent); a per-seller lock serializes payouts.
  Payout accounts are private: masked to the seller, full to admins (reads
  audited), in the seller's export (format 5), never on the storefront.
- Returns (`POST /orders/{id}/returns`, `/returns`, shops at
  `/seller/returns`): paid, delivered in the last 14 days, no refund
  request, one return per order (409 `return_exists`, `return_ineligible`).
  Optional `items` (lines and units, each line once, 1 up to the units
  bought, else 400) make it partial; none, or every unit, is the whole
  order. `refund_satang` is the order total for a whole order, else the
  items' value less their share of the order's discounts (`ShareOf`,
  rounded half up), shipping not refunded. A completed partial refund
  leaves the order delivered and paid with `refunded_satang`, and the seller
  ledger reverses only that share (shop discount share and commission
  recomputed, no shipping); the refund request carries `items_satang`.
  Kind refund or exchange; the shop approves (return instructions) or rejects (reason, 10+ characters), the customer records
  the return parcel or cancels while it waits, the shop confirms receipt.
  A refund return then opens the order's normal refund request through
  `RefundUsecase.CreateForReturn` (same checks, risk score and admin
  approval; do not pay out from the return itself); an exchange ends with
  the replacement parcel. Every step is a conditional status transition
  (409 `return_state_changed`) and sends `return_update` (`data.event`,
  pushed under orders). Open returns block account deletion; returns are in
  the export (format 10) and erased with the account. A received refund
  return can be put back into stock once (`POST /seller/returns/{id}/restock`):
  one transaction marks it, restores each committed reservation line (only
  the returned units for a partial return) and
  books a `restocked` inventory movement (the ledger is unique per
  reservation and type; 409 `already_restocked`). Exchanges are never
  restocked (409 `restock_unavailable`): the returned item stands in for
  the replacement. Migration v30 extends the ledger validator.
  Photos (`POST /returns/{id}/photos`, by the customer while `requested`, at
  most 3, else 409 `return_photos_full`) are stored like chat photos
  (`UploadPrivatePhoto`: random names, since the links work without signing
  in) and go with the account; export format 20.
  Admins read every shop's returns at `GET /admin/returns` (open, the
  default, oldest update first so stuck returns lead; closed; all; else
  400), shown read-only in Angular's Operations tab (and Flutter admin's
  Returns tab) with the refund request a refund return opened. Migrations v28
  and v29 (admin indexes). Seller analytics add `units_returned` and up to 10
  `return_products`: per product, of the units bought in the window (orders
  paid then, refunded ones included), how many came back in returns that were
  not declined or cancelled, the rate in basis points (half up) and units per
  reason; returns count by their order's date, not the request's.
- Reports (`POST /reports`): any signed-in user reports a review or a
  question (which covers its seller answer), and a chat participant reports
  the other side's message (`chat_message`; anyone else 404), once (409 `already_reported`,
  unique index), never their own (403 `own_content`), with a reason
  (spam, offensive, off_topic, personal_info, other) and an optional note of
  at most 500 characters (other needs 10; else 400 `invalid_report`).
  Nothing is hidden automatically: content stays public until an admin
  removes it. The queue (`GET /admin/reports`, Angular Operations panel and
  Flutter Reports tab) groups reports per item; admins dismiss (keeps it) or
  remove the review (rating recomputed in the same transaction), one review
  photo, the question, or the chat message (`DELETE /admin/chat-messages/{id}`:
  it stays in the chat as removed with an empty body; the queue shows that
  message only, never the rest of the private chat), with a reason. Every action is audited, closes the
  item's open reports and sends the author an in-app `content_removed`
  notification (never pushed; `data.removed` says what went). Photo files
  are deleted only when no other review shows them. Reports are the
  reporter's personal data: in the export (format 8) and erased with the
  account. Migration v26 indexes `content_reports`.
- The admin sales report also carries loyalty points (`points`): given, taken back,
  spent, given back and expired in the range (movements from `point_entries`, expired
  from what is left in `point_lots`), and what customers can spend or owe now, whatever
  the range. Migration v51 indexes the movements by time.
- The admin sales report (`GET /admin/sales?from&to`, Angular Sales tab)
  takes inclusive Asia/Bangkok dates (fixed UTC+7; both or neither, default
  the 30 days ending today, at most 366, else 400 `invalid_sales_range`).
  GMV is `total_satang` of orders paid that day (`paid_at`, legacy
  `created_at`), refunded orders included; refunds count on completion,
  cancellations (before payment) on `cancelled_at`, and commission comes
  from `seller_ledger` sales plus refund reversals. Every day has a row.
  The CSV export is built in the browser and prefixes formula-like text
  (seller and product names) with an apostrophe; keep that guard.
- Receipts (`GET /orders/{id}/receipt?lang=en|th`) are PDFs rendered from
  the stored order, owner only, once payment succeeded (refunded orders keep
  theirs; otherwise 409 `receipt_unavailable`), `Cache-Control: private,
  no-store`. Text is shaped with go-text/typesetting and drawn by glyph id so
  Thai marks stack correctly; the embedded Prompt font is OFL (keep
  `fonts/OFL.txt`). They say "not a tax invoice": do not call them one.
- Seller order files: `GET /seller/orders/export?from&to` is a CSV of the
  orders placed in inclusive Bangkok days (rules of the admin sales report; at
  most 5,000 orders, else 400 `order_export_too_large`), one line per product
  with the order's amounts on its first line only, names guarded against
  formulas. `GET /seller/orders/{id}/packing-slip?lang=en|th` is a PDF for the
  parcel, drawn like the receipt; it never shows prices and exists only for
  paid orders not cancelled or refunded (409 `packing_slip_unavailable`).
  Both carry addresses: own shop only, `Cache-Control: private, no-store`.
- The Flutter app bundles Inter (Latin) with Noto Sans Thai as its
  `fontFamilyFallback` (Thai), per character in both languages
  (`core/theme/app_fonts.dart`, variable fonts in `frontend/assets/fonts/`).
  Keep their OFL texts there: `AppFonts.registerLicenses` shows them on
  the licences page. Widget tests and goldens draw with the test font.
- Delivery dates: a shop may set `packing_days` (0-30), `delivery_min_days` and
  `delivery_max_days` (1-60, calendar days) in `PUT /seller/profile`, and its days off
  (`closed_weekdays` 1-7 from Monday, at least one day left to work, `closed_dates`, at
  most 60), which packing days skip while travel counts every day; leaving all
  three out keeps them (older apps), three zeros take them back. Only the server
  works out dates (`DeliveryTimes.Estimate`, Bangkok days, from the day a holiday
  ends): on the shop's profile, the shipping quote and, fixed at checkout, the
  order (`estimated_delivery_from`, `_until`). Without times nothing is shown.
- Ship alerts (`ship_alert_usecase.go`, migration v52): a checkout with delivery times
  stores the day to hand the parcel over (`ship_by`, packing days only) and
  `ship_alert: shop`. From 9:00 in Bangkok a worker sends the shop one `ship_due` a day
  with how many orders are due (an order placed today waits a day), and the day after
  `ship_by`, 24 hours after the order at the earliest, its customer one `order_late`.
  Both are pushed under orders. Shops without delivery times and older orders get none.
  Export format 28.
- Stock forecast (`GET /seller/stock-forecast`, Flutter `/seller/stock-forecast`,
  staff with `products` too): stock divided by the units paid for per day in the
  last 30 days, or since the product was added, each active variant on its own,
  the first to run out first. Refunded orders count as sold. Computed when it is
  read and never stored; what did not sell, hidden or switched off is left out.
- Order lists (`GET /orders`, `GET /seller/orders`) take `search` (at most 100
  characters, literal: product, the other side's name, tracking number, or the
  end of the order number) and `status`, applied before paging. Both use one
  filter (`orderListFilter`); the app shares `OrderListFilter` and its bar.
- Shipping many orders (`POST /seller/orders/ship`, Flutter `/seller/ship-orders`):
  a filled-in CSV (`GET /seller/orders/ship-file`) or a list, at most 200 orders.
  The app always sends `dry_run` first. Each order goes through
  `OrderUsecase.UpdateFulfillment` on its own, never one write for all, so ledger,
  notifications and tracking stay the same; an order that no longer waits is
  refused (`not_waiting`), so a list sent twice ships nothing twice. The file and
  the list leave out addresses and prices.
- Confirming receipt (`POST /orders/{id}/received`, customer): a `shipped` order is
  delivered at once, through the same write as the shop's own step (ledger sale with
  its hold, days for returns, points, review reminder). The shop gets `order_received`
  (pushed under orders). Repeating it changes nothing; any other status is 409
  `order_not_shipped`.
- Changing an order's address (`PUT /orders/{id}/shipping-address`, an entry of
  the customer's own address book): while the order waits for payment or is
  `paid`; from `processing` on 409 `address_change_closed`, decided by the
  conditional write on the status. Fees stay. A paid order's shop gets
  `address_changed` (pushed under orders), whose text never carries the address.
- Customer cancel (`POST /orders/{id}/cancel`) and expiry share one release
  path and cover every order of the checkout. Both cancel the provider payment
  before releasing stock; once the provider is processing or has completed it,
  cancel is refused (409 `payment_in_progress`) and expiry waits for the
  webhook. Pay-again reuses the checkout's intent.
- Cancel reasons: the cancel's optional body `reason` (400 `invalid_cancel_reason`;
  older apps send none) is stored as the order's `cancel_reason` by
  `OrderRepository.CancelByIDs`, the only way an unpaid order is cancelled. The
  system sets `expired` and `payment_failed`; `not_given` is counted, never
  stored. Shops see them in analytics, admins in the sales report.
- Shop cancel (`POST /seller/orders/{id}/cancel`, owner only, `shop_cancel_usecase.go`):
  a `paid` or `processing` order, for one of the shop's reasons (`out_of_stock`,
  `cannot_deliver`, `wrong_price`, `customer_asked`; else 409 `order_cancel_closed`, 400
  `invalid_cancel_reason`). One transaction cancels it, puts the committed units back
  (`restocked`, reason `shop_cancelled`), opens the full refund (`by_shop`, no admin
  approval), audits it and tells the customer. The order is `cancelled` but still paid
  until the refund completes, then `refunded`; points follow then, and the shop's ledger
  never had a sale. A coupon comes back when every order of the checkout that used it is
  cancelled (`GiveBack`); flash sale units stay used. The refund worker sends the refund
  to the provider and repeats it for at most 20 hours, because providers forget
  idempotency keys after a day; after that an admin resolves it. These refunds do not
  count in a customer's risk score, and the sales report counts them as refunds, not as
  cancellations. Migration v54, export format 30.
- Shop cancel of some lines (`items` in the same request): `Order.SplitLines` first moves
  the whole lines into an order of their own in the same checkout (`split_from`, same
  times, no shipping fee, its share of discounts, whole points), which then goes through
  the shop cancel above; the rest keeps its number and fee and ships. So a checkout can have
  two orders of one shop: read its reservations through `committedLines` with the order's
  own lines, never by shop alone. Both orders always add up to the first. Export format 31.
- Shipping is a per-shop fee per order (free from an optional threshold),
  added after coupons and included in the payment amount. Defaults are 0.
- Images are stored through the ImageStore port (S3 in production, local
  `/media` in development); documents keep references only. Never accept new
  base64 data URLs, and keep the backfill idempotent.
- Storefront product and shop search matches Thai terms as literal substrings
  (Thai has no spaces, and MongoDB's text index cannot split it); do not go
  back to `$text` alone, which misses a Thai word inside a name. Product
  search sorted by `relevance` (the app's default; without a search it is
  newest first) ranks in an aggregation: name 8, name prefix +4, category 3,
  description 1 per term, plus twice the text score, then sold count. A search
  without results retries with misspelled non-Thai words (4+ letters)
  corrected to the closest catalog word (1 edit up to 6 letters, 2 above;
  vocabulary from up to 5,000 products, cached 5 minutes) and returns
  `corrected_query`. Thai needs no dictionary: `thai_search.go` lays the text
  over the catalog's names letter by letter, so a typo or words in another
  order become parts of one name (at most 2 letters and 3 jumps). Hidden
  products' names are never used for corrections.
- Customer, seller and admin lists are paged (`page`, `limit` default/max
  100): `data` stays the array older clients read and `meta` sits beside it.
  Flutter reads them through `PagedList`/`PagedListNotifier` (Load more) and
  Angular admin users/products through Previous/Next; keep both reading `meta`.
  Admin users/products/orders take `search` (literal, case-insensitive, at
  most 100 characters) applied before paging; clients must not filter pages.
  Admin users also take `status` (all, active, banned, admin) the same way;
  both the Angular users tab and the Flutter admin status chips send it.
- Sign-in, registration and emailed-code endpoints are also limited per
  email (or signed-in user) across IPs; the 429 must look the same whether or
  not the account exists. With `RATE_LIMIT_REDIS_URL` both limiters share
  buckets in Redis across instances (hashed keys, per-instance fallback).
  Follow toggles, coupon quotes, chat writes, reports and customer return
  steps are limited per signed-in user (`USER_ACTION_RATE_LIMIT_*`, one
  bucket per group); an account keeps at most 20 push registrations (the
  newest, which are the ones pushed to). See
  [the 2026-12-11 security review](docs/security-review-2026-12-11.md).
  The public share pages have a per-IP bucket separate from the API's.
- Keep `backend/.env`, signing files, credentials, binaries and coverage artifacts
  out of staging. Preserve local files when removing tracked secret/config files.

## Commands and verification boundaries

From `backend/`: `go test ./...`, `go vet ./...`, `go build ./...`;
`./scripts/test-integration.ps1` runs the disposable MongoDB suite.
`./scripts/chat-load-test.ps1` load-tests live chat on two API instances
sharing Redis (`loadtest/chatload`, a Go driver since k6 has no SSE; stack
on ports 18091/18092): every stream must connect and every reply arrive,
p95 under 1 s. On 2026-12-11 1,000 streams and 3,000 cross-instance replies
all arrived (p50 26 ms, p95 58 ms). Streams shorter than the 5-minute
server limit, so reconnects are not exercised there.

`./scripts/offers-load-test.ps1` measures in about a minute what bundles and points add
to a checkout (`loadtest/offers.js`; the same stack and port 18090 as `load-test.ps1`).

From `frontend/`: `dart analyze`, `flutter test --exclude-tags integration`,
`flutter test --tags integration --exclude-tags real-backend`. CI also fails on
unformatted hand-written Dart (`dart format`, tall style, page width 100;
`*.g.dart` and gen-l10n output are skipped). Format with the workflow's
`git ls-files … | xargs dart format` command, not `dart format lib`, so
generated files keep their generators' layout.

From `web_dashboard/`: `npm run check:architecture`, `npm run check:types`,
`npm run test:coverage`, `npm run build`, `npm run e2e:ci`.
`npm run screens` rebuilds the UI screenshot catalogue (PNGs and PDF in
`test-results/screens`) on its own disposable stack (API port 18081, separate
from the 18080 E2E fixture). A new Flutter page needs an entry in
`tools/screens-catalogue.mjs`; `npm run test:tools` enforces it.
`npm run screens -- --only=f57,f10-` captures just the screens whose ids
start with those prefixes (and the ones they continue from) without
rebuilding the PDF; `theme: 'dark'` entries (the `f57*` section) render
the dark theme.

[The project guide](docs/project-overview.md#verification-and-current-results)
has the opt-in real-backend commands and the locally verified results.
[The Android verification record](docs/android-shopping-verification.md) documents
the complete shopping harness and native font/keyboard checks. Its host driver is
`frontend/test_driver/shopping_driver.dart`; `E2E_ARTIFACT_DIR` is required.
Run it only against the disposable fixture with `E2E_DISPOSABLE=true`.
The Android CI definition invokes `frontend/scripts/test-real-backend-android.sh`
from `frontend/`: English auth, then Thai shopping at native 200% font scale,
with settings restoration and evidence upload. The journey's
offline step asks the script through the log to switch airplane mode, so run
the target through the script. Its orchestration contract test
uses command stubs; this is separate from native end-to-end evidence.
`.github/workflows/ios.yml` compiles the iOS app unsigned on a Mac runner, started
by hand only (iOS is on hold); `test/ios_project_test.dart` checks the minimum
iOS version and the permission texts (`{en,th}.lproj/InfoPlist.strings`) anywhere.
Do not claim Stripe external execution, signed releases, iOS, or production
readiness from passing mock/backend/client tests.

Normal local API: `http://localhost:8080/api/v1`; Android emulator host:
`http://10.0.2.2:8080/api/v1`. Disposable E2E uses API port `18080`.
The environment example's host Mongo URI needs the service address when the API
runs inside Compose. Do not overwrite an existing local environment file.

## Current UI and verification state

The 2026-11-07 local snapshot passed package-root `dart analyze` and 205 Flutter
tests. Native Android shopping passed with Thai text at font scale 2.0, real API
and MongoDB persistence, and the development mock payment provider. Preserve the
scrolled catalog-footer checks, wrapping order/reservation content, localized
stock errors, cleared retry notifications and the five-tab bottom navigation
(Home, Wishlist, Cart, Notifications, Account; it replaced the drawer on
2026-12-09 and passed natively on 2026-12-10). On 2026-12-16 it became a
floating gradient bar over the page (see the feature map): tab pages with
their own list padding add `context.clearBottomInset`, and native journeys
tap tabs through `ShoppingTest.tapTab`, which reveals the bar when it has
slid away on scroll. It passed the full native
Android journey on 2026-12-23 (API 36, Thai at font scale 2.0).
Widget-test keyboard insets and native keyboard checks are separate evidence.

On 2026-11-30 the password-change and address-book work passed Go unit tests,
the disposable MongoDB integration suite, package-root `dart analyze` and 225
Flutter tests plus the deterministic customer journey. Native Android shopping
was not rerun after it: seeded fixture users have only the legacy free-text
address, which checkout still accepts, but that path has no native evidence.

Later on 2026-11-30 the emailed-code work (password reset, email verification,
SMTP adapter, migration v18) passed Go unit tests including an in-process SMTP
server, the disposable MongoDB integration suite, `dart analyze` and 235 Flutter
tests plus the journey. Delivery through a real SMTP provider is not verified.

Also on 2026-11-30, customer account deletion passed Go unit tests, a
MongoDB integration test of the full erasure (counters, anonymized order,
reusable email, rejected tokens), `dart analyze` and 239 Flutter tests plus the
journey. It is committed together with this note (see `git log`).

Privacy consents and the personal-data export then passed Go unit tests, the
disposable MongoDB integration suite, `dart analyze` and 255 Flutter tests plus
the journey. The in-app policy text is a draft the operator must replace.

Cancel and pay-again for unpaid orders then passed Go unit tests (including
stubbed Stripe intent cancel), the disposable MongoDB integration suite,
`dart analyze` and 265 Flutter tests plus the journey. On 2026-12-01 expiry also
started cancelling the provider intent (unit-tested, integration suite passed
with the mock provider, 266 Flutter tests). A real Stripe cancel and native
Android were not run.

On 2026-12-01 native Android was rerun (see the verification record): English
auth and the Thai shopping journey at font scale 2.0 passed after updating
both harnesses for the privacy checkbox and the longer profile. Dependencies
were upgraded so govulncheck reports nothing reachable (otel 1.47,
klauspost/compress 1.20.2, Go 1.26.11). Remote CI then passed at `8f43aae`
after fixing a gin test race, the Gradle `namespace` literal flutter_tools
needs on clean checkouts, and the runner JDK (pinned to 21). Real SMTP delivery
was deliberately left unverified.

Later on 2026-12-01 the uncommitted images, shipping, order timeline, ARB-only
copy, Flutter gate debt and backend lint/paging work passed Go unit and
integration suites (MongoDB plus an S3 mock), golangci-lint (0 issues), Angular
checks, `dart analyze`, 287 Flutter tests plus the journey, the Flutter gate
with 0 findings, and native Android (English auth, Thai shopping at font scale
2.0) on a cold-booted API 36 emulator. Client paging of the eight lists was
added afterwards and passed 296 Flutter tests, the journey, the gate, 57
Angular tests with build and e2e, and the same native Android run. The shared
Redis limiter followed (unit, Redis and two-instance integration tests).
Server-side admin search then passed Go unit and integration suites,
golangci-lint, `dart analyze`, 299 Flutter tests, 59 Angular tests with build
and e2e; native Android was not rerun (admin-only change).
On 2026-12-02 the Thai Android journey gained address-book checkout, a shop
shipping fee, pay-again and cancel. They passed natively after two checkout
fixes: the chosen address no longer resets when its card scrolls away, and
the needs-review address summary no longer overflows at 200% text.
Flutter now has 300 tests. Later that day the journey added email verification
and password reset with codes mailed over SMTP to a Mailpit fixture service.
This found and fixed router refreshes on every user update. Profile photo
upload (system picker replaced, permission granted by the runner) and account
deletion (refused with open orders, then completed) followed, fixing login
messages set before the redirect; Flutter has 304 tests.
On 2026-12-02 CI rendering moved to Skia (`E2E_NO_IMPELLER=true`): Impeller on
the GPU-less runner crashed the emulator itself. A UI detail batch (plurals,
line items, sold-out state, shared status badges, skeletons, Hero images,
count badges) then passed 322 Flutter tests and the native runner.
On 2026-12-07 the Thai journey added flash sales, back-in-stock alerts,
product Q&A and receipt download and passed natively (API 36, font scale
2.0); it found that new notifications needed a pull to refresh, now fixed
by reloading the list when the screen opens.

On 2026-12-10 (committed locally per section, not pushed) abuse limits, Thai
search, admin access management, outbox dead letters and reservation
reconcile, the k6 load test, the signed release workflow and customer-shop
chat passed `go vet`/`go test`, golangci-lint (0 issues), the full
disposable MongoDB/S3/Redis integration suite, `dart analyze`, 396 Flutter
tests plus the deterministic journey, 134 Angular tests with build and e2e,
the catalogue tool tests and a one-minute k6 run. Native Android (API 36,
`scripts/test-real-backend-android.sh`) then passed English auth and the
Thai journey at font scale 2.0 with the five-tab navigation and a new chat
step. That run found two issues, both fixed: the auth test waited for a
profile button the longer account hub no longer builds unscrolled, and an
"Added to cart" message covered the Cart tab's checkout button (the shell now
clears messages when switching tabs).

Later on 2026-12-10 (committed locally, not pushed) Flutter moved to 3.50.2 / Dart 3.14.2 (CI
pins the same) with every package on its latest major, `material_ui` imports
(Flutter 3.47 deprecated `package:flutter/material.dart`), AGP 9.3.1, Gradle
9.5.0, built-in Kotlin without the Kotlin Gradle plugin and compileSdk 37.
`dart analyze` is clean, 396 Flutter tests plus the journey pass, and native
Android passed again (emulator on `-gpu host`; software rendering crashes it
under Impeller). `flutter_skill_lints` 0.16.0 is adopted in stages (2026-12-11):
the plugin runs, and the rules that still fail are switched off one by one
under `diagnostics:` in `frontend/analysis_options.yaml` with their
finding counts (124 rules and about 4,800 findings at first; 50 rules
still off on 2027-01-02).
Treat that list as a backlog: fix a rule, delete its line, keep
`dart analyze` clean; never add a rule to it to silence new code. Push now
registers the Firebase Installation ID (`register()`/`onRegistered`,
Android meta-data `firebase_messaging_installation_id_enabled`) as
`kind: fid`, which the FCM adapter sends as HTTP v1 `message.fid`; older
apps' tokens (no kind) still go out as `message.token`. A real push on a
device is unverified: no Firebase project is configured here. From the Claude desktop app, Gradle needs
`JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=<path outside AppData>`.

## Git state and authorization

On 2026-12-01 `main` was pushed to `origin/main` with explicit authorization,
through `562dfb8` (backend, dashboard, frontend and docs commits for the work
above). All three workflows passed on it: backend with the now-blocking
golangci-lint v2.15.0 job (0 issues), race tests and the MongoDB, S3-mock and
Redis integration suites; the frontend with 296 tests and the API 35 Android
journey; and the Angular quality gate. Later explicitly authorized pushes
reached `706502f` on 2026-12-02 (admin search, native checkout evidence,
the address fix, and the Flutter and Angular visual refresh). Its last runs
passed: frontend at `125ca9c` with the Pixel 7 Android journey (after one
rerun: the registration keyboard did not appear on the first attempt,
since retried by the harness), and Angular with the contrast check at
`706502f`. Subsequent explicitly authorized pushes reached `b2f9804` on
2026-12-07 (danger styling, Angular system dark mode, accessibility checks,
CI Skia rendering and bounded adb cleanup, Flutter admin user-status filter,
UI detail batch, opt-in `SEED_DEMO_CATALOG`, one-command UI screenshot
catalogue `npm run screens`, back-in-stock alerts, Android Gradle 8.14.3 /
AGP 8.11.1 / Kotlin 2.2.20 / NDK alignment, product Q&A, PDF order receipts,
flash sales, Flutter 7-tab admin moderation, and native Android API 36
evidence at 358 Flutter tests).

Device push notifications and per-category push preferences were then completed
and verified locally on 2026-12-07 across `backend/` (migration v22,
`push_tokens`, `notification_preferences`, leased `PushDelivery` worker, `fcm`
HTTP v1 and `log` adapters, OpenAPI, `.env` examples, export format v4, account
erasure; `go test`/`go vet`/`go build`/`golangci-lint` 0 issues and the full
disposable MongoDB/S3/Redis integration suite pass) and `frontend/`
(`firebase_messaging`, `PushGateway`, `push` feature with `PushLifecycle`,
`PushBootstrap`, `PushPreferencesCard` in `NotificationsScreen`, EN/TH ARB
copy, generated providers; `dart analyze` clean, 364 Flutter tests plus the
deterministic journey pass; real FCM delivery on a device remains unverified).
Local commits were created per section with explicit user authorization.
An explicitly authorized push on 2026-12-11 reached `70a4647` (the
2026-12-07 to 2026-12-11 sections: push, chat, search, returns, the Flutter
3.50 / AGP 9 upgrade and the staged lint adoption); its backend run failed
only govulncheck, fixed locally by the Go 1.26.12 commit. Untracked `ui-screenshots/` (local PDF/PNG dump) and
`.sonar-config.json` remain excluded from commits. Check `git status` and
`git log origin/main..main` for local commits ahead of `origin/main`. The
original 443-path inventory is historical, not a current count.
A request to edit or document the project does not authorize additional commits,
a push, or a pull request; obtain explicit authorization for those actions.
