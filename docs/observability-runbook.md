# Production observability runbook

Every mobile and admin-dashboard request carries:

- `X-Request-ID`: the incident/support reference shown to the user.
- `traceparent`: the W3C distributed-tracing context.
- `X-Trace-ID`: the server trace ID returned by the API.

The API writes `request_id`, `trace_id`, `span_id`, `route`, `status`, and
`latency_ms` as indexed JSON fields. It never logs request bodies, bearer
tokens, passwords, Stripe secrets, or personal profile data.

Firebase project activation and release-symbol verification are documented in
[`firebase-observability-setup.md`](firebase-observability-setup.md).

## Start the local monitoring profile

PowerShell:

```powershell
$env:OTEL_EXPORTER_OTLP_TRACES_ENDPOINT = "http://jaeger:4318/v1/traces"
docker compose --profile monitoring up --build
```

Bash:

```bash
OTEL_EXPORTER_OTLP_TRACES_ENDPOINT=http://jaeger:4318/v1/traces \
  docker compose --profile monitoring up --build
```

- Prometheus alerts: `http://localhost:9090/alerts`
- Grafana (dashboards, metrics, logs): `http://localhost:3001`
- Jaeger traces: `http://localhost:16686`
- Alertmanager: `http://localhost:9093`
- Mailbox that receives the alert emails: `http://localhost:8025`

Before launch, replace the receiver in `monitoring/alertmanager/alertmanager.yml`
with the team's Slack, Discord, PagerDuty or email address. Until then alerts
only reach the local mailbox.

After changing anything in `monitoring/`, run `bash monitoring/check.sh`. To
try the whole setup without touching the development data, use the
disposable stack: `bash monitoring/stack.sh up -d --build --wait` (addresses in
`testdata/docker-compose.observability.yml`), then
`bash monitoring/stack.sh down --volumes`. On that stack
`node monitoring/drill.mjs` stops MongoDB and one API replica on purpose and
checks that the logs, the traces and the alert email lead to the cause.
`node monitoring/alert-drill.mjs` (about 20 minutes) breaks Stripe, email,
the log collector and MongoDB, and waits for the email of each alert on them.

A MongoDB that hangs completely does not raise `EcommerceSlowDatabase`: the
API then sends it no commands, so none is slow. `EcommerceWorkerStalled` and
`EcommerceHighServerErrorRate` report that case.

## Diagnose an API failure without a blind search

1. Copy the reference from the Flutter error or admin dashboard. Prefer
   `trace_id`; `request_id` also works.
2. In Grafana, Explore, data source Loki, search for it:

   ```logql
   {service=~"backend|worker"} | trace_id="<value>"
   {service=~"backend|worker"} | request_id="<value>"
   {service=~"backend|worker", level="ERROR"} | json
   ```

   Logs are kept for 14 days.
3. Open the line and follow "Open trace" to Jaeger; "All logs of this request"
   lists the request's other lines. From a span, "Logs for this span" leads
   back. Check the server span status, route, duration, and failing child
   dependency. Only sampled requests have a trace
   (`OTEL_TRACES_SAMPLER_ARG`, 10% by default), though every line has a
   `trace_id`; use 1 locally to keep all of them.
4. Use Prometheus to determine blast radius:
   `sum by (route, status) (rate(http_requests_total{status=~"5.."}[5m]))`.
5. If no server log or trace exists, the request never reached the API. Check
   the `EcommerceBackendDown` alert, load balancer/DNS/TLS, and the
   Crashlytics `api_request_failed` event carrying the client request ID.

Local exact-ID lookup:

```powershell
docker compose logs backend --no-color | Select-String '"trace_id":"<value>"'
```

```bash
docker compose logs backend --no-color | grep -F '"trace_id":"<value>"'
```

## What to do for each alert

Panel names are those of the Grafana dashboard "E-commerce overview".

### EcommerceBackendDown

- `docker compose ps`: did the containers exit? Their last log lines say why (`{service="backend"}` in Loki still has them).
- "failed to run database migrations" or "failed to connect to MongoDB": check MongoDB first.
- Containers run but do not answer: check memory and restart one instance.

### EcommerceInstanceUnreachable

- The other instances still serve. Look at this instance's memory, goroutines and last log lines.
- Restart it if it hangs; keep its log.

### EcommerceHighServerErrorRate

- "Server errors by route" names the route.
- Logs: `{service="backend", level="ERROR"} | json | route="<route>"`; the `errors` field has the cause, the trace the failing call.
- Started with a release? Roll it back first.

### EcommerceSlowAPI

- "Slowest routes", then a trace of that route: the longest span is the cause.
- Compare with the MongoDB and provider panels.

### EcommerceNotificationFanoutFailing

- Logs: `{service=~"backend|worker"} |= "notification fanout"`; the line has `event_key`, `seller_id` and the error.
- Events are retried for about 15 minutes before they are dead-lettered.

### EcommerceNotificationFanoutDeadLetter

- Dashboard (Angular admin), Operations tab: the event shows its last error.
- Fix the cause, then replay the event there.

### EcommerceNotificationFanoutWorkerStalled

- In the scaled stack, check that the `worker` process runs: API replicas do not run it.
- Otherwise MongoDB is usually unreachable; see the logs.

### EcommerceRefundReconciliationFailing

- Logs: `{service=~"backend|worker"} |= "refund reconciliation"`.
- Check the provider ("Provider failures"). Refunds are retried by themselves; do not pay out by hand before the provider shows the state.

### EcommerceRefundReconciliationWorkerStalled

- As for EcommerceNotificationFanoutWorkerStalled. Refunds wait and none is lost.

### EcommercePaymentNotApplied

The amount or currency differs from the checkout (`mismatch`), or applying the event failed (`error`), for example because the order had already expired.

- Logs: `{service="backend", level=~"ERROR|WARN"} | json | path="/api/v1/payments/stripe/webhook"`, then the lines of that request.
- Look the payment up in the Stripe dashboard. If it succeeded and the order is cancelled, refund it there.
- Stripe repeats an event that got an error, so a short outage heals itself: check that the order is paid now.

### EcommercePaymentWebhooksMissing

The order is paid; only the notice was lost. The customer waited until the reservation time ran out (or until they tapped pay or cancel).

- Stripe dashboard, Developers, Webhooks: is the endpoint enabled, and what did it get as an answer?
- A changed signing secret shows as 400 answers of `/api/v1/payments/stripe/webhook` in the logs.
- No deliveries at all: the public address, its certificate or a firewall.

### EcommerceProviderFailing

The breaker closes by itself on the first successful probe.

- Check the provider's status page, then "Provider failures" and "Provider latency" on the dashboard.
- Trace a failed checkout: the provider span holds the error.
- If only this deployment fails, check the API key and outgoing network access.

### EcommerceEmailsNotDelivered

- Logs: `{service="backend"} |= "email not delivered"` shows the mail server's answer.
- Check SMTP credentials, the sending quota and whether the sender address is still verified.
- Failed messages are not kept (they hold codes): customers ask for a new code once mail works.

### EcommerceWorkerStalled

- Logs: `{service=~"backend|worker", level="ERROR"}` around the time it stopped; usually MongoDB is unreachable.
- A stalled `reservation_expiry` keeps unpaid stock locked, so treat it first.
- A stalled `sales_projection` only leaves the popularity sort behind; the
  sales wait and are counted once it runs again.
- Restarting the worker process is safe: work is claimed with leases.

### EcommerceWorkerItemsFailing

- "Worker failures" on the dashboard shows since when.
- Logs: `{service=~"backend|worker", level=~"ERROR|WARN"}`; follow a line's trace to the failing call.

### EcommerceRequestsRefused

- Check "Requests in progress" and "Slowest commands": slow MongoDB fills the slots as surely as traffic does.
- With healthy latency it is real load: add API replicas (`API_REPLICAS`).
- With one abusive client, lower `RATE_LIMIT_RPS`.

### EcommerceSlowDatabase

- "Slowest commands" and "Most time spent" on the dashboard name the command and collection.
- Logs: `{service=~"backend|worker"} |= "slow mongodb command"`.
- A command that became slow after a release usually misses an index; all commands slow at once means CPU, memory or disk.

### EcommerceMonitoringDown

- `docker compose --profile monitoring ps`, then that container's own log with `docker compose logs`.
- Alloy remembers where it stopped and sends what Docker still has once it is back.
- Nothing here notices that Prometheus or Alertmanager themselves are gone: have an outside uptime check watch both.

## Required production values

```text
OTEL_SERVICE_NAME=ecommerce-backend
APP_VERSION=<release version or git SHA>
OTEL_EXPORTER_OTLP_TRACES_ENDPOINT=https://<collector>/v1/traces
OTEL_TRACES_SAMPLER_ARG=0.1
```

The backend refuses to start in `APP_ENV=prod` without a trace endpoint. Use
TLS and authentication headers at the collector or private-network boundary.
