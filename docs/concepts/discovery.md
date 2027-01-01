# How does monitoring notice a lost replica?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Observability

Prometheus discovers backend and worker addresses every ten seconds and normally scrapes every 15 seconds.

```mermaid
flowchart TD
    A["DNS discovery"] --> B["Scrape metrics"]
    B --> C["Check for any healthy API"]
```

## Follow the implementation

A stopped container can disappear from DNS entirely.

[prometheus.yml · L23–32](../../monitoring/prometheus.yml#L23-L32)

```yaml
- job_name: ecommerce-backend
  metrics_path: /metrics
  dns_sd_configs:
    - names: [backend, worker]
      type: A
      port: 8080
      refresh_interval: 10s
  relabel_configs:
    - source_labels: [__meta_dns_name]
      target_label: service
```

## Outcome and limits

The critical rule looks for absence of any successful backend scrape for a minute. One known failed target has a separate warning. Worker health alone cannot establish API availability.

[alerts.yml · L4–14](../../monitoring/alerts.yml#L4-L14)

```yaml
- alert: EcommerceBackendDown
  # A stopped container leaves Docker's DNS and its series ends, so
  # "no API answers" is an absence, not up == 0.
  expr: absent(up{job="ecommerce-backend",service="backend"} == 1)
  for: 1m
  labels:
    severity: critical
  annotations:
    summary: E-commerce API is unreachable
    description: Prometheus has been unable to scrape any API instance for more than one minute.
    runbook: docs/observability-runbook.md#ecommercebackenddown
```

## Check it

[Verification source · alerts.test.yml](../../monitoring/alerts.test.yml)

Compare service labels in discovery with the absent expression. Inspect monitoring/alerts.test.yml for synthetic series.

Related · [Can the site answer requests while background work stops?](process-roles.md)

---

Previous · [Why is a trace ID missing in Jaeger?](trace-sampling.md)

Next · [How slow is the slowest five percent of requests?](latency.md)
