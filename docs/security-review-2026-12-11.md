# Security review of the 2026-12-10/11 features

Scope: customer-shop chat (live events, blocking, reported messages), push
registration by Firebase Installation ID, relevance search with typo
correction, returns and exchanges (with the admin list and restocking).
Method: source review of the handlers, use cases and repositories, then
tests for each fix. This is a code review, not a penetration test.

## Fixed

| Finding | Risk | Fix |
| --- | --- | --- |
| One account could hold any number of chat event streams open (each up to 5 minutes, a goroutine, a socket and a subscription). | Resource exhaustion by a single signed-in user. | At most `MaxChatStreamsPerUser` (5) open streams per account per API instance; more get 429 `rate_limited`. Unit test `TestChatStreamsPerUserAreCapped`. |
| `POST /reports` had no per-account limit. | One account could flood the moderation queue across many items (each item once). | Per-account action limit, bucket `report` (`USER_ACTION_RATE_LIMIT_*`). |
| Customer return steps (request, cancel, shipped) had no per-account limit. | Notification churn to shops; bounded by one return per order, so low. | Per-account action limit, bucket `returns`. |
| Push registrations were stored without limit per account (pushes already went to the newest 20 only). | Unbounded storage from one account. | Registering keeps the newest `MaxPushTokensPerUser` (20) and deletes older ones. Integration test `TestPushTokensArePrunedToTheNewest`. |

## Checked, no change needed

- Chat event streams authenticate with the `Authorization` header only (no
  token in the URL, so none in access logs) and check that the caller is a
  participant before subscribing; non-participants get 404 like the other
  chat routes. Events carry no content: the app re-reads messages through
  the normal, authorized endpoint.
- Chat, report and return text is stored as plain text; Flutter renders it
  with `Text` and Angular with interpolation, both escaped. The admin report
  queue shows only the reported chat message, never the rest of the chat.
- Search terms are quoted (`regexp.QuoteMeta`) before any MongoDB pattern is
  built, in both the substring filter and the ranking stage; the typo
  correction only reads catalog words.
- Returns: every step checks ownership (customer or the order's shop) and is
  a conditional status transition; refunds still go through the normal
  refund request and admin approval. The admin list is admin-only and
  exposes the customer's name, not their ID or contact details. Restocking
  is the shop's own return only, once (conditional update plus the ledger's
  unique index), inside one transaction.
- Push: a registration moves to the account that last registered it (a
  device that signs in elsewhere stops getting the old account's pushes).
  Taking over a device's pushes would need its FCM token or installation ID,
  which the app never exposes.

## Residual risks

- Fixed later on 2026-12-11: the stream cap is shared through Redis when
  `CHAT_EVENTS_REDIS_URL` is set (leases in a per-account sorted set that
  expire after the longest stream plus a minute; integration test
  `TestRedisSlotsCapStreamsAcrossInstances`). Without Redis, or while it
  is unreachable, the cap stays per instance (5 × N with N instances).
- Action limits use per-instance buckets unless `RATE_LIMIT_REDIS_URL` is
  set, as for the existing follow, coupon and chat limits.
- No external penetration test, fuzzing or dependency review beyond
  govulncheck (clean on go1.26.12) was done.
