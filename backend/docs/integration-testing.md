# Backend integration testing

The integration suite exercises the production Gin router, application use
cases, MongoDB repositories, migrations, transactions, and HTTP contracts as a
single system. It uses an isolated MongoDB 7 single-node replica set on port
`27019`; it never connects to the normal development database on port `27018`.

## Run the suite

Docker Desktop must be running. From the backend directory:

```powershell
.\scripts\test-integration.ps1
```

The script starts the disposable database, waits for replica-set readiness,
runs the build-tagged tests, and removes the container even when a test fails.
The `internal/app` tests run in three parallel parts (`-Parts 1` runs them one
after another); a failed run prints where its full output is kept.
Use `-KeepDatabase` only when investigating a failed test locally.

To run the tagged tests against an already-running compatible replica set:

```powershell
$env:MONGO_TEST_URI = 'mongodb://localhost:27019/?replicaSet=rs0&directConnection=true'
go test -tags=integration -count=1 ./internal/app
```

Without `MONGO_TEST_URI`, the tagged suite skips rather than risking a connection
to a developer or production database.

## Stripe test-mode payment and refund

The Stripe adapter has an opt-in provider E2E test. It creates and confirms a
PaymentIntent with Stripe's test Visa payment method, then refunds the same
amount. The test refuses any key that does not start with `sk_test_`.

```powershell
$env:STRIPE_TEST_SECRET_KEY = '<Stripe test-mode secret key>'
go test -tags=integration -count=1 -run TestStripeTestModePaymentAndRefund ./internal/adapter/payment
Remove-Item Env:STRIPE_TEST_SECRET_KEY
```

With Docker Desktop running, the same key also enables the full application
contract: authenticated cart checkout, real test-mode confirmation, signed
payment webhook, seller delivery, customer refund request, admin approval,
real test-mode refund, signed refund webhook, and final order reconciliation.

```powershell
$env:STRIPE_TEST_SECRET_KEY = '<Stripe test-mode secret key>'
.\scripts\test-integration.ps1
Remove-Item Env:STRIPE_TEST_SECRET_KEY
```

When the environment variable is absent, this test reports `SKIP`; it never
falls back to a development or live key.

## Covered contracts

- Authentication registration, login, refresh, logout, role checks, and bans.
- Seller product creation and public product pagination.
- Customer cart, checkout idempotency, payment confirmation, and orders.
- Concurrent checkouts against one remaining unit: exactly one succeeds, stock
  remains zero, and exactly one reservation is stored.
- `executionStats` query-plan checks for reservation expiry, seller inventory
  history, customer checkout status, stuck refund recovery, and refund event
  history. Each contract asserts the intended compound index and rejects
  collection scans.
- Cold-start recovery: production workers start after an already-expired
  checkout exists, release its reservation, restore stock, and reconcile the
  checkout, payment, and order states.
- Customer reservation/payment status, seller inventory movements, and admin
  expired/stuck reservation monitoring.
- Seller order visibility and fulfillment transitions.
- Admin statistics, bounded operations pagination, moderation, and audit logs.
- Refund-provider identity, state, and webhook-event indexes plus MongoDB
  validators introduced by migration 14.
- Success envelopes, validation errors, stable error codes, correlation IDs,
  DTO field presence, and sensitive-field absence.

Every top-level test creates a uniquely named database, runs all migrations,
seeds the standard local accounts, and drops that database during cleanup.
