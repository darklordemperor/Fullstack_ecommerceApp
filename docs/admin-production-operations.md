# Admin production operations

This document describes the implemented admin control flow and the remaining
deployment controls. The Angular dashboard consumes only authenticated
`/api/v1/admin/*` endpoints; every API failure displays the backend request or
trace reference returned in the response headers.

## Implemented flows

| Flow | Admin capability | Source of truth |
|---|---|---|
| Orders | Filter and paginate by fulfillment and payment state | `orders` |
| Transactions | Inspect provider, reference, amount, discounts, and payment state | `orders` |
| Transportation | Inspect address, method, carrier, tracking number, shipped/delivered timestamps | `orders` |
| Coupons | See platform/seller owner, creator role/id, quota, reservations, per-user limit, and budget | `coupons` |
| Coupon users | Drill into reserved, redeemed, and released claims with customer and checkout attribution | `coupon_redemptions` + safe `users` projection |
| Runtime queues | Monitor notification fanout pending/processing/completed/failed state and oldest pending work | `notification_outbox` |
| Review queues | Monitor open/urgent support and pending/manual-review refunds | `support_tickets`, `refund_requests` |
| Admin access | An `admin_manager` can create a standard `admin`; new admins cannot create more admins | `users.role` |
| Audit | Record actor, target, action, request/trace IDs, timestamp, and non-secret metadata for admin creation, bans, seller approval, product deletion, product-question removal, and flash-sale cancellation | `admin_audit_logs` |

The original `/api/v1/admin/orders` response is unchanged for backward
compatibility. The web control desk uses the bounded
`/api/v1/admin/operations/orders` projection.

## Privilege model

- Migration 9 grants `admin_manager` to administrators that existed before the
  deployment. This is the one-time bootstrap trust boundary.
- A newly created account receives only `admin`.
- Creating an account requires `admin_manager` even though all other admin
  routes require `admin`.
- Admin passwords are 12–72 characters and must contain lowercase, uppercase,
  and numeric characters. The password is bcrypt-hashed and never returned.
- The API prevents an administrator from banning their own account.
- The general user-ban endpoint cannot ban another admin account. Admin
  lifecycle changes go through `PUT /admin/admin-accounts/{id}/access`
  (Angular users tab, "Manage access" on another admin's row): an
  `admin_manager` re-enters their password and gives a 10-500 character
  reason to set the target to `admin`, `admin_manager` or `none`.
  `none` keeps the account's other roles (or makes it a customer), deletes
  all its refresh tokens, and admin routes refuse its remaining access token
  at once, because role checks read the database. A manager cannot change
  their own access, so the platform always keeps at least one manager. Each
  change is audited as `admin_access.changed` with the reason. To offboard
  someone completely, remove their access, then ban the now-customer account.
- There is deliberately no public role-edit endpoint.

For a fresh demo database, the seeded `admin@example.com` account has both
roles. Production must not enable demo seeding.

## Incident workflow

1. Open **Orders & payments** and filter the reported payment or fulfillment
   state.
2. Copy the order ID, provider reference, tracking number, and the request
   reference shown by the dashboard error.
3. Search structured backend logs by `request_id`, then follow its `trace_id`
   across API and database spans.
4. Check **Operations** for failed or stalled notification fanout and review
   queues.
5. Use `/metrics`, Grafana, and the alerts documented in
   `docs/observability-runbook.md` for time-series diagnosis.
6. Confirm a privileged change in the admin audit timeline before changing
   database state manually. Paste a request or trace ID into the audit search
   to find the exact attributable action.

Do not retry ambiguous payment or refund provider operations without an
idempotency key or verified provider state.

### Recovery tools (Operations tab)

- **Stuck reservations → Reconcile.** Runs the path the checkout's payment
  state calls for: an expired unpaid checkout goes through expiry (provider
  payment cancelled first; if the provider is already taking the money the
  result is `waiting_for_payment` and the webhook decides), a paid or refunded
  checkout commits leftover reservations, and a failed one releases them.
  Repeating it is safe (`nothing_to_do`). Audited as `reservation.reconciled`
  with the outcome. Prefer it to editing reservations by hand.
- **Dead-lettered fanout events → Replay.** The fanout worker gives an event
  10 deliveries with doubling backoff (capped at five minutes, about fifteen
  minutes in all), then marks it `dead` instead of retrying forever; the
  `notification_fanout_events_total{result="dead"}` counter goes up. Fix the
  cause shown as the last error, then replay: attempts reset and recipients
  already notified are skipped by their dedupe keys. Audited as
  `outbox_event.replayed`.

## Deployment checks

1. Test migration 9 against a production-sized database snapshot.
2. Verify the deployment migration completes within the server's current
   30-second startup migration deadline. Pre-create the new indexes during a
   maintenance window if the collections are large.
3. Log in again after migration so the dashboard receives the updated
   `admin_manager` role in its user payload.
4. Create a standard admin and confirm an `admin_account.created` audit row.
5. Confirm the new standard admin receives HTTP 403 from
   `POST /api/v1/admin/admin-accounts`.
6. Exercise order filters, a coupon redemption drill-down, and fanout health
   against staging data.
7. Keep Prometheus `/metrics` private to the monitoring network. Do not expose
   it through the public ingress.

## Known production follow-ups

- Replace temporary-password admin account creation with an expiring email
  invite and MFA enrollment (customer password reset and email verification over
  SMTP are implemented).
- Consider full-text or indexed prefix search for admin user/product/order lists
  if collection sizes outgrow the current paged literal `search` and `status`
  filters.
- Consume shipping-carrier webhooks and display scan-level tracking events;
  the current model stores seller-entered carrier/tracking and shipped/delivered
  milestones.
- Verify external Stripe test-mode refund execution before release. Provider
  refund submission, signed webhook handling, and leased reconciliation are
  implemented; admin approval leaves `approved_pending_provider` until provider
  outcome. External Stripe tests were skipped on 2026-11-07 because no test key
  was configured. See [current project status](project-overview.md).
- Stream immutable audit records to retention-controlled external storage or a
  SIEM; MongoDB is currently the online operational copy.
- Materialize long-range business analytics into warehouse/time-bucket
  projections if control-plane aggregate scans become expensive.

<!-- DATABASE_ARCHITECTURE:START -->
## Database Architecture Summary

The project uses MongoDB, so PostgreSQL 18-specific UUIDv7, temporal, and
skip-scan features are not applicable.

### Collections modified or created

| Collection | Change | Rationale |
|---|---|---|
| `users` | Backfill `admin_manager` for existing admins | Bootstrap a bounded grant authority |
| `coupons` | Add `created_by_id` and `created_by_role` | Attribute platform and seller campaigns |
| `coupon_redemptions` | Add admin drill-down index | Bound coupon-user audit queries |
| `orders` | Add admin status/payment pagination indexes | Avoid full scans for operational filters |
| `admin_audit_logs` | New append-only operational audit collection | Attribute privileged changes |

### Indexes added

| Collection | Index | Purpose |
|---|---|---|
| `orders` | `admin_orders_status_created` | Fulfillment filter + newest order |
| `orders` | `admin_orders_payment_created` | Payment filter + newest order |
| `orders` | `admin_orders_status_payment_created` | Combined filter + newest order |
| `coupon_redemptions` | `admin_coupon_usage_created` | Coupon/status drill-down |
| `admin_audit_logs` | `admin_audit_created` | Newest audit timeline |
| `admin_audit_logs` | `admin_audit_actor_created` | Actor investigation |
| `admin_audit_logs` | `admin_audit_request_created` | Direct request-ID correlation |
| `admin_audit_logs` | `admin_audit_trace_created` | Direct distributed-trace correlation |

### Migration safety

- Migration 9 is append-only, idempotent in its update/index operations, and
  backward compatible with older API readers.
- Existing coupon records that cannot be attributed are marked
  `legacy_unknown`; attribution is never fabricated.
- Index build duration must be measured on a production-sized snapshot because
  startup migrations currently have a 30-second deadline.

**Verified At:** 2026-07-23
<!-- DATABASE_ARCHITECTURE:END -->
