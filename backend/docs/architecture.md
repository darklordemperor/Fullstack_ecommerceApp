# Backend architecture

The Go API uses Clean Architecture with manual constructor injection. Package
dependencies point inward, while `internal/app` is the composition root that
wires concrete adapters to application use cases.

```text
backend/
├── cmd/
│   └── api/                         # Minimal process entrypoint
├── internal/
│   ├── app/                         # Composition and process lifecycle
│   ├── application/
│   │   └── usecase/                 # Application business workflows
│   ├── domain/
│   │   ├── model/                   # Business entities and request values
│   │   ├── errors.go                # Business error vocabulary
│   │   └── ports.go                 # Repository and gateway interfaces
│   ├── adapter/
│   │   ├── email/                   # SMTP and development log email senders
│   │   ├── http/
│   │   │   ├── handler/             # Gin delivery adapters
│   │   │   ├── httpx/               # HTTP response helpers
│   │   │   └── middleware/          # Authentication, per-IP/per-account rate-limit, observability
│   │   ├── imaging/                 # JPEG re-encoding, EXIF stripping, thumbnailing
│   │   ├── mongodb/
│   │   │   ├── db/                  # Connection, document codecs, ordered migrations
│   │   │   └── repository/          # MongoDB port implementations
│   │   ├── payment/                 # Mock and Stripe payment/refund adapters
│   │   ├── push/                    # FCM HTTP v1 and development log push senders
│   │   ├── receipt/                 # HarfBuzz text shaping and embedded-font PDF receipts
│   │   ├── redisratelimit/          # Shared Redis Lua token-bucket store with local fallback
│   │   └── storage/                 # S3-compatible and local-disk media storage
│   ├── platform/
│   │   ├── config/                  # Environment configuration
│   │   ├── metrics/                 # Operational metrics
│   │   └── observability/           # Logging and tracing
│   └── architecture/                # Dependency-boundary tests
└── api/                              # OpenAPI contract
```

## Dependency rule

- `domain` cannot import application, adapters, platform services, or the
  composition root.
- `application` depends only on domain packages and the Go standard library.
- `adapter` implements domain ports and may invoke application use cases, but
  cannot import the composition root.
- `platform` is independent cross-cutting infrastructure and cannot depend on
  application or adapter packages.
- `app` may depend on every layer because it is the composition root.
- `cmd/api` imports only `internal/app` and contains no business logic.

The test in `internal/architecture` enforces these package-level rules.

## Composition and integration tests

`internal/app.New` constructs the complete HTTP application around an existing
MongoDB connection. The production runner owns connection and process
lifecycle, while the build-tagged integration suite supplies an isolated test
database and drives the same Gin router through `httptest`. This prevents test
wiring from drifting away from production wiring.

The integration runbook is in [`integration-testing.md`](integration-testing.md).

## Persistence mapping

Domain entities use the storage-neutral `model.ID` value object and contain no
MongoDB imports or BSON tags. The MongoDB adapter owns ObjectID conversion and
document field names through its registry codecs and document models. This keeps
the existing ObjectID-backed collections and JSON API contract stable while
preventing database concerns from leaking into domain ports or use cases.

The architecture tests reject MongoDB dependencies in the domain/application
layers and reject BSON tags in domain models.

## Inventory reservation and payment reconciliation

Checkout owns a short-lived stock reservation rather than a permanent sale.
The cart use case atomically decrements available stock and inserts one
`stock_reservations` document per checkout line in the same MongoDB transaction.
Each reservation follows one terminal state transition:

```text
reserved --confirmed payment--> committed
reserved --failed/expired-----> released --restore quantity--> product stock
```

`expires_at` drives the managed expiry worker. It is deliberately not the TTL
field: deleting an active record would lose the information needed to restore
stock. `purge_at` is assigned only after commit or release, and MongoDB TTL
indexes remove those terminal audit records after the configured retention
period.

Payment webhook event IDs are inserted into `payment_webhook_events` inside the
same transaction as checkout, order, coupon, and reservation changes. The
provider event ID is the document key, so a retry is a no-op and cannot commit
or restore inventory twice. Its TTL is longer than the provider retry window.

Refund approval uses a separate `RefundGateway` output port. The Stripe adapter
submits the original PaymentIntent reference and immutable satang amount with a
stable `refund:<request-id>` idempotency key. Approval does not mark the order
refunded; the signed provider event drives the terminal transition:

```text
pending/manual_review --admin approves--> approved_pending_provider
approved_pending_provider --refund.succeeded--> completed + order refunded
approved_pending_provider --refund.failed/canceled--> provider_failed
```

Refund webhook IDs share the durable provider-event receipt collection. A
unique partial `(payment_provider, provider_refund_id)` index prevents one
provider refund from being attached to multiple requests. The recovery worker
atomically leases due rows through
`refund_reconciliation_claim_v2` on
`(status, next_reconcile_at, _id, reconcile_lease_until)`, retrieves the
existing provider refund, validates its immutable payment/amount/currency
identity, and reconciles the refund plus order inside one transaction. Failed
lookups use capped exponential backoff. The admin recheck endpoint only clears
the lease and schedules an immediate lookup; it never creates a second refund.
Placing the deterministic `_id` tie-breaker before the lease range preserves
the worker's due-time sort in index order and avoids a blocking in-memory sort.

Customer order details read a customer-owned checkout projection that combines
payment and reservation state without exposing internal user or seller IDs.
Sellers read an immutable `inventory_movements` ledger: reserve entries reduce
available stock, release entries restore it, and commit entries record the
payment decision with a zero delta because the stock was already deducted.
The unique `(reservation_id, type)` index makes ledger writes idempotent, while
the `(seller_id, created_at, _id)` index supports bounded newest-first pages.

Admins read an operations projection of still-reserved rows whose `expires_at`
is in the past. Rows are labelled `expired` during the short reconciliation
grace period and `stuck` afterward, so operators can distinguish normal worker
lag from reservations that require investigation.
