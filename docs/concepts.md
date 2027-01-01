# A purchase across two shops

Mali wants a notebook and a lamp from different sellers. She needs one payment, two parcels and a way to check what happened if the network fails. Mali, sellers Dao and Kit, and administrator Arun are fictional. Prices are illustrative.

[README](../README.md) · [Browse all guides](#guide-index) · [Source map](feature-map.md) · [Review record](task-log.md#documentation-review)

The journeys describe implemented paths in the local source. **Runtime unverified** applies to the full multi-shop scenario and external services. The deterministic Flutter journey exercises a smaller purchase. Each guide gives a check to perform, separate from the [observed results](task-log.md#documentation-review). Business paths below use the [OpenAPI](../backend/api/openapi.yaml) base `/api/v1`.

## Find a product and ask a shop

1. Mali opens a shared product on Flutter. A [typed route](concepts/routing.md) can display it before login. The home tab requires a session. She signs in with `POST /auth/login`. An invalid password stops token issuance. [Dio](concepts/dio.md) coordinates later refreshes.
2. She types a Thai term. [Suggestions](concepts/suggestions.md) pause before requesting `GET /products/suggestions?q=…`. The catalog combines [literal Thai matching](concepts/thai-search.md) with category, price and [rating](concepts/rating-filter.md). Cached public responses can lag. Personal votes use a separate authenticated read.
3. She asks Dao about the lamp. A [product question](concepts/product-questions.md) is public. For private details she starts a [conversation](concepts/chat.md) with `POST /conversations`. The API checks the shop, participant and any attached product. MongoDB stores the message and unread count before publication.
4. Dao's open thread receives a [changed event](concepts/live-chat.md) from `GET /conversations/{id}/events` and reloads messages. A block refuses further writes. A lost hint can delay display until reconnection or refresh. Look at [the live chat client tests](../frontend/test/chat_live_test.dart) and [integration fixture](../backend/internal/app/chat_integration_test.go) for the two sides.

[![Flutter screens and Angular components call the API through separate state and network layers](architecture/frontend-architecture.svg)](architecture/frontend-architecture.svg)

## Place the order

Mali uses `POST /cart/add`, selects both lines, chooses an address and checks the shipping quote. The [checkout screen](../frontend/lib/features/checkout/presentation/screens/checkout_screen.dart) dispatches to [Riverpod](concepts/checkout-state.md). For example, 300 and 700 baht of merchandise, a 100 baht platform discount and two 30 baht deliveries total **960 baht** or **96,000 satang**. This assumes both shipping fees apply.

[![Checkout creates pending orders before the provider confirms payment](architecture/business-sequence.svg)](architecture/business-sequence.svg)

1. Flutter sends `POST /cart/checkout` with a bearer identity, retry key, selected lines, optional coupons and address ID. [Gin validates the key](concepts/api-contract.md). The [cart service](../backend/internal/application/usecase/cart_checkout.go) checks for replay before relying on a cart that a previous attempt may already have emptied.
2. The process takes [product turns](concepts/product-turns.md). Inside a [transaction](concepts/transactions.md) the service reloads the user and cart, snapshots the address, reprices each line, reserves stock conditionally and records movements. It claims limited deals and coupons, calculates shop shipping, saves two orders, the remaining cart and the checkout record. A holiday or insufficient stock aborts that group.
3. The turn can pass after primary commit. The [acknowledgement](concepts/commit-acknowledgement.md) still waits for majority durability. The [handler](../backend/internal/adapter/http/handler/cart_handler.go) then prepares payment. A successful response includes `checkout_id`, `order_ids`, `orders_created`, `cart` and `payment` within `data`.
4. On submission Flutter [refreshes order providers and clears coupons](../frontend/lib/features/checkout/presentation/screens/checkout_screen.dart). One order opens detail. Two open the order list. A payment presentation failure can still offer a link to saved orders. The [order timer](concepts/order-polling.md) checks pending detail every five seconds while active.
5. Stripe's verified event enters `POST /payments/stripe/webhook`. The transaction records a [provider receipt](concepts/webhooks.md), validates the payment and commits reservations, order state and promotion usage. Recording the pending [sales projection](concepts/sales-projection.md) keeps the product counter out of settlement. Mock confirmation is a separate development path.

[![Go composition root, request handlers and background workers share application use cases](architecture/backend-architecture.svg)](architecture/backend-architecture.svg)

## Recover a lost response

| What Mali sees | Server decision | Safe next action |
| --- | --- | --- |
| No response to checkout | Commit may already have happened | Retry the identical selection with the [same key](concepts/idempotency.md). After losing client state, inspect orders first. |
| Paid replay after the hold deadline | Returns paid status | Open orders and skip the payment sheet. |
| Pending order | `POST /orders/{id}/payment` can reuse the intent | Resume payment on that order. |
| Cancellation refused | `POST /orders/{id}/cancel` covers the entire checkout. Provider processing can block release. | Wait for settlement or [recovery](concepts/expiry.md). |
| 409 `checkout_closed` | The old attempt failed or expired | Flutter can issue a fresh key. Review current prices and availability. |
| Sold count unchanged | Projection may still be pending | Check order status and worker health before assuming payment failed. |

```mermaid
flowchart TD
    A["No confirmation"] --> B{"Stored checkout status"}
    B -->|Paid| C["Show the saved orders"]
    B -->|Pending| D["Check provider state"]
    B -->|Closed| E["Review basket before new attempt"]
    D -->|Matched payment| F["Apply settlement checks"]
    D -->|Still processing| G["Keep the hold and recheck"]
    D -->|Safe cancellation| H["Release stock and claims"]
```

Use the error's request ID and trace ID to [locate the request](concepts/request-logs.md). A missing trace can reflect [sampling](concepts/trace-sampling.md). Check [EcommercePaymentWebhooksMissing](concepts/missing-webhooks.md) and [the runbook](observability-runbook.md) before interpreting delayed confirmation. [Checkout tests](../backend/internal/application/usecase/checkout_test.go) use doubles. [The retry integration test](../backend/internal/app/checkout_retry_integration_test.go) needs the database fixture.

## Deliver, return and reconcile

Dao opens her paid order in Flutter and calls `PUT /seller/orders/{id}/fulfillment` through the seller UI. The API checks the [approved seller](concepts/permissions.md) and order ownership. Processing precedes shipping with a tracking number and carrier. Kit controls only his own order. A competing change can invalidate the expected previous state. Reload before retrying.

[![A customer has many checkout records with seller orders, stock reservations and movement history](architecture/database-erd.svg)](architecture/database-erd.svg)

Delivery writes the [seller ledger](concepts/seller-ledger.md) and notification in the fulfillment transaction. The optional [parcel worker](concepts/parcel-tracking.md) invokes that same workflow. [Email](concepts/order-email.md) and [push](concepts/push.md) can arrive later or be skipped. Mali can download the [receipt](concepts/receipts.md) after payment.

```mermaid
flowchart TD
    A["Delivered within 14 days"] --> B{"Return accepted by shop?"}
    B -->|No| C["Show refusal reason"]
    B -->|Yes| D["Buyer ships back and shop receives"]
    D -->|Exchange| E["Record replacement parcel"]
    D -->|Refund| F["Open a refund request"]
    F --> G{"Admin approves?"}
    G -->|Yes| H["Await verified provider result"]
    G -->|No| I["No provider refund"]
```

Mali opens `POST /orders/{id}/returns` for the lamp and follows the parcel steps above. The [return use case](../backend/internal/application/usecase/return_usecase.go) evaluates eligibility per order. Returning the entire lamp order includes that shop's shipping even though Mali keeps the notebook. For a [partial return](concepts/returns.md) shipping stays paid. A shop can [restock](concepts/restocking.md) received refund items once. An exchange follows the replacement branch.

Arun reviews `GET /admin/returns` and the linked refund request. Approval can leave a pending provider result. A [leased worker](concepts/refund-reconciliation.md) retrieves it without submitting a second refund. Completion reverses the appropriate earnings. Compare [returns integration tests](../backend/internal/app/returns_integration_test.go) with the [sales report](concepts/sales-report.md). Investigate `EcommerceRefundReconciliationWorkerStalled` before assuming a provider declined payment.

## Keep a shop current

Dao downloads `GET /seller/products/export`, previews a CSV via `POST /seller/products/update-file` and reviews changes before applying them. The [stock comparison](concepts/inventory-file.md) guards intervening sales. A qualifying price cut queues a wishlist event in the same transaction. The [fanout worker](concepts/outbox.md) rechecks eligibility before notifying interested buyers. Check [dead letters](concepts/dead-letters.md) if the update saved but no one received a notice.

## Guide index

Follow Previous and Next for the complete sequence. Read the source excerpts as implementation evidence. The checks describe expected behavior unless the review record reports an observed result. Line references follow the reviewed revision and may move after edits.

### Service boundaries

| Guide | Follow the decision |
| --- | --- |
| [Who decides whether an order can be placed?](concepts/architecture.md) | Gin handler → CartUsecase → Domain contracts |
| [How does a cart get a database and a payment service?](concepts/wiring.md) | MongoDB repositories → Cart dependencies → Cart handler |
| [Can the site answer requests while background work stops?](concepts/process-roles.md) | APP_ROLE → API or worker or both → Selected jobs |
| [Why does a running server refuse traffic?](concepts/readiness.md) | Readiness probe → MongoDB ping → Ready or unavailable |
| [What happens to an in-flight order during restart?](concepts/shutdown.md) | Termination signal → Stop workers and drain → Disconnect and join |
| [Where do large or slow requests stop?](concepts/middleware.md) | Incoming request → Route deadline → Body limit |
| [Why can checkout get a busy response?](concepts/load-shedding.md) | Arrival → Wait for local capacity → Proceed or 503 |
| [How can support identify a failed request?](concepts/api-errors.md) | Rejected input → Error envelope → Form or support reference |

### Checkout and stock

| Guide | Follow the decision |
| --- | --- |
| [What does a second tap on Checkout do?](concepts/checkout-state.md) | Tap → Submission flag → Completion or error |
| [Did a timeout create two orders?](concepts/idempotency.md) | Same selection → Customer and key lookup → Replay or conflict |
| [Why did one basket produce two orders?](concepts/order-splitting.md) | Selected lines → Group by seller → One order per shop |
| [Can stock disappear without an order?](concepts/transactions.md) | Reserve and log → Apply discounts and shipping → Save orders and cart |
| [Who gets the last unit?](concepts/stock-guard.md) | Requested quantity → Conditional decrement → Reserve or reject |
| [Can two carts lock the same products in opposite order?](concepts/product-turns.md) | Sort unique IDs → Take local turns → Proceed or release |
| [When may the next buyer proceed?](concepts/commit-acknowledgement.md) | Primary commit → Release local turn → Wait for majority |
| [Why reject a price of 10.005 baht?](concepts/money.md) | Baht input → Whole satang → Shipping and total |
| [Can a shop close after I add a product?](concepts/shipping.md) | Apply coupons → Read shop rates → Fee or holiday refusal |
| [Can two customers claim the last discounted unit?](concepts/flash-sales.md) | Stock reserved → Claim limited units → Redeem or release |
| [Does editing my address change yesterday's parcel?](concepts/address-snapshots.md) | Choose owned address → Copy shipping details → Pending order |
| [Who funds a discount across two shops?](concepts/coupon-stacking.md) | Reserve eligible discounts → Allocate to orders → Add shipping |
| [Will a past order be charged again immediately?](concepts/buy-again.md) | Past order → Check remaining capacity → Update cart |

### Payments and recovery

| Guide | Follow the decision |
| --- | --- |
| [Why is an order visible after the payment sheet failed?](concepts/payment-preparation.md) | Saved checkout → Prepare payment → Session or closed |
| [Can repeated provider callbacks pay twice?](concepts/webhooks.md) | Parse signed event → Record receipt → Apply once or ignore |
| [What makes an order paid?](concepts/settlement.md) | Match reference and THB amount → Commit reservations → Transition pending checkout |
| [What if payment succeeds just before the hold expires?](concepts/expiry.md) | Expired hold → Consult provider → Recover or continue cancellation |
| [Why is the sold count behind a paid order?](concepts/sales-projection.md) | Paid order → Pending sales event → Worker updates counts |
| [Why is the receipt button unavailable?](concepts/receipts.md) | Owner lookup → Payment eligibility → Private PDF |

### Fulfillment and accounting

| Guide | Follow the decision |
| --- | --- |
| [Who marks a parcel delivered?](concepts/parcel-tracking.md) | Carrier events → Fulfillment transition → Seller sale |
| [How much comes back for one returned item?](concepts/returns.md) | Paid and delivered → Eligible lines → Refund less discount share |
| [Can a shop put the same return back twice?](concepts/restocking.md) | Received refund return → Mark once → Restore inventory and ledger |
| [What if the refund confirmation never arrives?](concepts/refund-reconciliation.md) | Lease a request → Ask provider → Reconcile or reschedule |
| [When does a sale become withdrawable?](concepts/seller-ledger.md) | Delivered sale → Hold and adjustments → Available balance |
| [Which day gets a late-night sale?](concepts/sales-report.md) | Bangkok dates → UTC window → Daily totals |

### Identity and privacy

| Guide | Follow the decision |
| --- | --- |
| [Why can a correct password still fail?](concepts/login.md) | Password comparison → Account and second step → Issue session |
| [Why is a recently accepted authenticator code refused?](concepts/two-factor.md) | Claim attempt → Time step or recovery code → Consume once |
| [Does an old access token keep working after a ban?](concepts/bearer-auth.md) | Bearer token → Signature and identity → Current account |
| [Why can a repeated refresh sign me out?](concepts/refresh.md) | Lookup token hash → Reject reuse or revoke → New pair |
| [Does the email response mean an account exists?](concepts/password-reset.md) | Well-formed email → Generic acceptance → Bounded code check |
| [Can any signed-in user edit a shop?](concepts/permissions.md) | Authenticated account → Seller role → Approved seller |
| [Can a manager promote their own account?](concepts/admin-access.md) | Manager request → Target and password checks → Audit change |
| [What can a customer download about themselves?](concepts/privacy-export.md) | Policy acceptance → Account activity → Versioned export |
| [Can I close my account with a pending order?](concepts/erasure.md) | Password and eligibility → Transactional erasure → Photo cleanup |

### Catalog and seller tools

| Guide | Follow the decision |
| --- | --- |
| [Why can part of a Thai name match?](concepts/thai-search.md) | Split terms → Literal Thai match → Weighted relevance |
| [Why does the app wait before suggesting products?](concepts/suggestions.md) | Typing pause → Validate length → Products and shops |
| [Can one basket reveal what another person bought?](concepts/recommendations.md) | Paid baskets → Distinct customers → Eligible related items |
| [How can a limited coupon survive simultaneous checkouts?](concepts/coupons.md) | Create counter if missing → Compare reserved plus used → Claim allowance |
| [Can a seller preview a CSV before publishing?](concepts/product-import.md) | Preview rows → Shop lock → Insert valid products |
| [Can yesterday's spreadsheet undo today's sales?](concepts/inventory-file.md) | Compare original stock → Reject stale edit or update → Queue price changes |
| [Will repeated stock checks send duplicate alerts?](concepts/restock-alerts.md) | Sold-out subscription → Worker sees stock → Deduplicated notice |
| [Can a shop vote for its own review?](concepts/review-votes.md) | Check author and shop → Write vote and count → Public helpful total |
| [Will editing a shop reply notify the buyer again?](concepts/review-replies.md) | Shop ownership → Save one reply → Notify on first reply |
| [Can a user report somebody else's private chat?](concepts/moderation.md) | Reported message → Check participation → Accept or conceal |
| [Does sorting by stars remove poorly rated products?](concepts/rating-filter.md) | Minimum stars → Validate integer → Filter before paging |
| [Can I keep asking a shop the same public question?](concepts/product-questions.md) | Signed-in asker → Check ownership and open count → Shop answer |
| [Can another customer continue my support ticket?](concepts/support.md) | Find ticket → Check owner → Append if open |
| [What does a product photo store in MongoDB?](concepts/media.md) | Process JPEG → Thumbnail then full image → Return references |
| [What remains after a moderator removes a chat message?](concepts/audit.md) | Reason and audit → Remove and resolve → Refresh open chat |

### Messaging and delivery

| Guide | Follow the decision |
| --- | --- |
| [Why does the shop get just one notification for several messages?](concepts/chat.md) | Participant and block checks → Commit message → Notify first unread |
| [How does an open chat catch up after losing Wi-Fi?](concepts/live-chat.md) | Changed event or disconnect → Read newest page → Reconnect after loss |
| [What if the two chat participants use different API replicas?](concepts/pubsub.md) | Committed change → Redis channel → Instance subscribers |
| [Why does a sixth chat window stop updating?](concepts/stream-limits.md) | Acquire account slot → Watch chat → Release or expire |
| [How does a product change reach many shoppers?](concepts/outbox.md) | Save product and event → Worker delivers → Mark complete |
| [What happens when a notification keeps failing?](concepts/dead-letters.md) | Failed fanout → Back off → Retry or dead letter |
| [Can a paid order exist without a confirmation email?](concepts/order-email.md) | Stored notification → Verified address and preference → Send and record |
| [Why is there an inbox item but no phone alert?](concepts/push.md) | Queued notification → Preference check → Device delivery |

### Client behavior

| Guide | Follow the decision |
| --- | --- |
| [Can a guest open a shared product?](concepts/routing.md) | Incoming location → Session redirect policy → Public page or sign-in |
| [What if several app requests expire together?](concepts/dio.md) | Unauthorized response → Share refresh future → Retry or sign out |
| [Can a late page overwrite a new search?](concepts/paging.md) | Load more → Check current list → Append unseen IDs |
| [How soon will a pending purchase update?](concepts/order-polling.md) | Read order → Choose active delay → Refresh status and detail |
| [How does a Thai product name display in English mode?](concepts/localization.md) | Language and theme → Text styles → Per-character fallback |
| [How does a seller see a different dashboard from an admin?](concepts/dashboard.md) | AuthStore → Role branch → Admin seller or login |
| [Why can a dashboard count differ from the database total?](concepts/signals.md) | Loaded users → Computed signals → Rows keyed by ID |
| [Why does typing wait before the users table changes?](concepts/admin-search.md) | Typing → 350 ms pause → Filtered server page |
| [Where does the dashboard get its authorization header?](concepts/browser-session.md) | Browser storage → HTTP interceptor → Bearer request |
| [Why does a deployed dashboard contact the wrong server?](concepts/api-origin.md) | Runtime configuration → Local or same-origin fallback → HTTP client |

### Storage and performance

| Guide | Follow the decision |
| --- | --- |
| [What stops two starting replicas applying the same upgrade?](concepts/migrations.md) | Acquire lease → Apply pending versions → Record success |
| [Can adding API replicas overload MongoDB?](concepts/connection-pool.md) | Process starts → Mongo client pool → Server selection |
| [Why might a large basket be slower than a product list?](concepts/batch-reads.md) | Product IDs → Batch read or per-line lookup → Fresh stock decisions |
| [Why does the catalog return fewer rows than an admin list?](concepts/catalog-pages.md) | Validate limit → Sort and skip → Catalog page |
| [Can two visitors share the same catalog response?](concepts/public-cache.md) | Public GET → URI lookup → Hit or coordinated miss |
| [Can an older read refill the cache after an edit?](concepts/cache-invalidation.md) | Write invalidates → Generation changes → Discard old fill |
| [Do two replicas double the request budget?](concepts/rate-limits.md) | Incoming request → Shared bucket → Local fallback on error |
| [Who spends the last request token?](concepts/redis-buckets.md) | Redis clock → Refill and spend → Save with expiry |
| [Why might Stripe receive no request during an outage?](concepts/circuit-breaker.md) | Repeated provider failures → Temporarily open → One trial call |

### Deployment and recovery

| Guide | Follow the decision |
| --- | --- |
| [Why does the host database URL fail in a container?](concepts/compose.md) | Host port or service DNS → Mongo replica set → API transactions |
| [Does the runtime carry the compiler?](concepts/container-image.md) | Go build stage → Copy server → Unprivileged runtime |
| [Can a proxy retry a busy checkout?](concepts/load-balancing.md) | nginx → API replica → Response or limited failover |
| [How do we distinguish an archive from a usable backup?](concepts/backups.md) | Dump with oplog → Verify scratch restore → Keep and rotate |

### Observability

| Guide | Follow the decision |
| --- | --- |
| [How can an operator follow one failed request?](concepts/request-logs.md) | Request context → Structured fields → Search by reference |
| [Why can last month's incident be missing from Grafana?](concepts/log-retention.md) | Selected containers → Alloy processing → Loki retention |
| [Why is a trace ID missing in Jaeger?](concepts/trace-sampling.md) | Span context → Sampling decision → Optional OTLP export |
| [How does monitoring notice a lost replica?](concepts/discovery.md) | DNS discovery → Scrape metrics → Check for any healthy API |
| [How slow is the slowest five percent of requests?](concepts/latency.md) | Histogram buckets → Five-minute p95 → Persistent warning |
| [Why does monitoring warn about a paid order?](concepts/missing-webhooks.md) | Provider lookup → Recovered payment → Warning over one hour |
| [Why did several alerts produce fewer messages?](concepts/alert-routing.md) | Firing rules → Group and inhibit → Local mailbox |

### Verification and delivery

| Guide | Follow the decision |
| --- | --- |
| [What must a checkout client send?](concepts/api-contract.md) | Versioned POST → Validate retry key → Bind optional selection |
| [Does a passing unit suite cover real database behavior?](concepts/backend-ci.md) | Race and coverage tests → Disposable services → Tagged packages |
| [Does a green widget test demonstrate native checkout?](concepts/flutter-ci.md) | Analyze and test → Deterministic journey → Emulator harness |
| [Can a green browser test coexist with API errors?](concepts/browser-tests.md) | Chromium smoke tests → Isolated API → Opt-in real journey |
| [What can block the dashboard build?](concepts/quality-gates.md) | Tests and coverage → Build budgets → Review artifact |
| [Which checks run when dependencies stay unchanged?](concepts/security-scans.md) | Push PR or schedule → History and API image → Periodic service report |
| [Can a fast checkout still oversell?](concepts/load-tests.md) | Concurrent purchases → Measure latency → Reconcile units |

### Client integration and release

| Guide | Follow the decision |
| --- | --- |
| [Why does a browser block an API call that works from a terminal?](concepts/cors.md) | Browser origin → Allowed methods and headers → Readable response |
| [Why does a second field appear after sign-in?](concepts/login-form.md) | Submit form → Inspect error code → Request second factor |
| [What if a shop name looks like a spreadsheet formula?](concepts/csv-export.md) | Report values → Guard text and quote fields → CSV rows |
| [Why did the shopping tabs disappear while scrolling?](concepts/floating-tabs.md) | Vertical scroll → Choose bar visibility → Keep final row reachable |
| [Will a narrow screen still have usable controls?](concepts/accessibility.md) | Window width → Adapt layout → Check semantics and contrast |
| [Why can the emulator reach a server that the browser cannot?](concepts/mobile-endpoints.md) | Explicit build URL → Environment checks → Platform fallback in development |
| [Does every app session appear in Firebase?](concepts/mobile-telemetry.md) | Enabled and initialized → Record API attributes → Submit trace |
| [Does a successful mobile build put the app in a store?](concepts/release-builds.md) | Workflow trigger → Build platform artifact → Verify output |
