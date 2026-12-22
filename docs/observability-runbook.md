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

Configure an Alertmanager/Grafana contact point in the deployment platform
before launch; this repository cannot choose the team's PagerDuty, Slack, or
email destination safely.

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

## Required production values

```text
OTEL_SERVICE_NAME=ecommerce-backend
APP_VERSION=<release version or git SHA>
OTEL_EXPORTER_OTLP_TRACES_ENDPOINT=https://<collector>/v1/traces
OTEL_TRACES_SAMPLER_ARG=0.1
```

The backend refuses to start in `APP_ENV=prod` without a trace endpoint. Use
TLS and authentication headers at the collector or private-network boundary.
