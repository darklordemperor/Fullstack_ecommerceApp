# P3 Marketplace Growth

P3.1 through P3.4 now provide seller/platform promotions, public storefronts,
seller following, durable follower notifications, and shareable marketplace
links.

## P3.2 Public seller storefront

Customer-facing behavior:

- Public profile with verified/preferred state, follower count, product count,
  categories, location, description, shipping policy, and return policy.
- Trust metrics: weighted product rating, rating count, paid units sold,
  fulfillment response rate, on-time shipping rate, and average ship time.
- Active public shop vouchers with a compact response that excludes internal
  budget, funding, ownership, and redemption fields.
- Bestseller, newest, and all-product sections.
- Server-side storefront search, category filtering, sorting, and pagination.
- Seller names link to the storefront from product, cart, and order surfaces.
- Sellers can edit their public content and policies from the Flutter seller
  dashboard. Image inputs accept only complete HTTPS URLs.

Metrics are computed from public product and order projections. `sold_count` is
materialized onto products and updated exactly once per paid checkout.

## P3.3 Followed shops and follower rewards

- Follow/unfollow is idempotent and a customer cannot follow their own shop.
- The Following screen lists shops and lets the customer control alerts per
  shop.
- Only followers with `notifications_enabled=true` receive product/voucher
  fan-out.
- Product and visible voucher publication writes a durable outbox event in the
  same MongoDB transaction as the business change.
- A leased background worker fans out in deterministic 500-recipient batches.
  Per-recipient dedupe keys make retries safe.
- Delivery rechecks that the product or voucher is still active before sending,
  so deleted products and expired/paused vouchers are skipped.
- Draft and code-only vouchers do not notify. Initial publication or a
  transition from inactive to active/scheduled does.
- A seller may create a `followers` voucher. Its once-ever follow reward ledger
  is unique by `(user_id, seller_id)`, so unfollow/refollow cannot grant it
  again. The reward is also checked when the coupon is redeemed.

The outbox stores the event key, attempts, lease owner, next availability, and
last error. Worker logs include the event key, seller ID, attempt, retry time,
and error; alerting can therefore start from an exact event rather than a blind
log search.

## P3.4 Marketplace links

- Flutter routes `/products/:id` and `/sellers/:seller` are public and work for
  cold and warm navigation.
- Product and seller share actions generate canonical HTTPS URLs with UTM
  attribution.
- Android App Links and iOS Universal Links are wired with release-time
  placeholders.
- The backend serves Android and Apple association documents from production
  configuration.
- Backend-rendered HTML supplies canonical and Open Graph metadata when the app
  is not installed or a crawler opens the link.
- Deleted/suspended targets return stable non-cacheable 404 pages. Backend
  dependency failures return non-cacheable 500 pages with a safe trace/request
  reference.
- Deep-link opens from shared URLs emit `marketplace_deep_link_open`.

Production values and physical-device acceptance are documented in
`docs/p3-deep-link-deployment.md`.

## API contracts

Important endpoints:

| Method | Path | Auth |
| --- | --- | --- |
| `GET` | `/api/v1/sellers/{seller}` | Public |
| `GET` | `/api/v1/sellers/{seller}/products` | Public |
| `GET` | `/api/v1/sellers/{seller}/vouchers` | Public |
| `GET` | `/api/v1/sellers/{seller}/follow-status` | Customer |
| `PUT/DELETE` | `/api/v1/sellers/{seller}/follow` | Customer |
| `PATCH` | `/api/v1/sellers/{seller}/follow/notifications` | Customer |
| `GET` | `/api/v1/users/me/followed-sellers` | Customer |
| `GET/PUT` | `/api/v1/seller/profile` | Approved seller |
| `GET/POST` | `/api/v1/seller/coupons` | Approved seller |
| `PATCH` | `/api/v1/seller/coupons/{id}/status` | Coupon owner |

`backend/api/openapi.yaml` documents query parameters, compact response shapes,
validation, auth, status codes, and the follower-only voucher visibility.

## MongoDB architecture

MongoDB is the datastore in this project; this is the P3 data architecture
artifact.

| Collection | Relationship and purpose | Integrity and important indexes |
| --- | --- | --- |
| `seller_profiles` | One public projection per approved seller | Unique `seller_id` and `slug`; public text and popularity indexes |
| `seller_follows` | Many-to-many user/shop graph plus alert preference | Unique `(user_id, seller_id)`; `(seller_id, notifications_enabled, user_id)` fan-out scan |
| `seller_follow_rewards` | Immutable once-ever reward grant | Unique `(user_id, seller_id)`; coupon lookup index |
| `products` | Seller catalog plus trust projections | Seller/newest, seller/category, and seller/sold-count bestseller indexes |
| `orders` | Immutable seller name and paid/fulfillment facts | Seller/time/status indexes used by public metrics |
| `product_sales_projection_events` | Exactly-once paid-checkout projection marker | Unique checkout `_id`; creation-time operations index |
| `coupons` | Platform/seller promotion definitions | Owner, status/window, and seller public-voucher indexes |
| `coupon_redemptions` | Reservation/redemption per coupon/checkout | Unique `(coupon_id, user_id, checkout_key)` |
| `coupon_user_counters` | Per-user reserved/redeemed totals | Unique `(coupon_id, user_id)` |
| `notification_outbox` | Durable product/voucher fan-out work | Unique `event_key`; status/availability/lease claim index |
| `notifications` | Customer inbox | Unique partial `(user_id, dedupe_key)` prevents retry duplicates |

Multi-document operations use MongoDB transactions. Production must use a
replica set or sharded cluster; standalone MongoDB does not support these
transactions.

## Migration v8 rollout

Migration `storefront_trust_follow_rewards_and_fanout`:

1. Initializes missing product `sold_count`.
2. Suspends public profiles for users already banned before deployment.
3. Backfills order `seller_name` from line snapshots.
4. Rebuilds sold counts from paid, non-cancelled, non-refunded order lines.
5. Creates storefront, reward, public-voucher, fan-out, outbox, dedupe, and
   projection-event indexes.

Before production:

1. Back up `products`, `orders`, `seller_profiles`, `seller_follows`,
   `coupons`, `notifications`, and the new P3 collections.
2. Run migrations against a staging copy and inspect duplicate-key/index
   conflicts.
3. Reconcile a sample of bestseller counts against paid order lines.
4. Confirm MongoDB transactions work in the target topology.
5. Deploy the backend before publishing clients that expose P3.2–P3.4.
6. Keep the previous application image and database backup available for
   rollback. Do not remove the new fields during application rollback.

## Production monitoring

Use these exact correlation fields:

- HTTP/API: `X-Request-ID`, `X-Trace-ID`, W3C `traceparent`.
- Client telemetry: API route/status/error code plus request/trace reference;
  never log tokens or payment client secrets.
- Notification fan-out: `event_key`, `seller_id`, `attempt`, `retry_at`.
- Deep links: resource type/ID and UTM source/medium.

Alert on:

- sustained 5xx rate for marketplace/API routes;
- readiness failures;
- fan-out events repeatedly returning to failed/pending;
- repeated fan-out failures or a worker poll heartbeat older than two minutes;
- payment webhook errors or idempotency conflicts;
- abnormal follow/reward or coupon-redemption rates.

## Remaining production enhancements

These are later enhancements, not blockers for the delivered P3 scope:

1. Push delivery (FCM/APNs) consuming the in-app notification stream.
2. Coupon edit versioning/audit history and settlement reports split by
   `funded_by`.
3. Done 2026-12-10: admin reservation reconcile and fanout dead letters with
   replay (see the admin operations guide's recovery tools).
4. Done 2026-12-10: per-user limits on follow toggles and coupon quotes, and
   a per-IP limit on share pages (see the feature map's HTTP surface). Follow
   rewards were already once per customer and shop; abuse through many
   accounts is left to registration limits and monitoring.
5. Real-Mongo transaction integration tests and automated Android/iOS
   lifecycle E2E in CI device farms.
