# How slow is the slowest five percent of requests?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Observability

Grafana estimates the 95th percentile from rates of histogram buckets.

```mermaid
flowchart TD
    A["Histogram buckets"] --> B["Five-minute p95"]
    B --> C["Persistent warning"]
```

## Follow the implementation

Roughly five percent of observations lie above that boundary. The query aggregates across instances before estimating the percentile.

[overview.json · L243–251](../../monitoring/grafana/provisioning/dashboards/overview.json#L243-L251)

```json
{
  "refId": "A",
  "datasource": {
    "type": "prometheus",
    "uid": "prometheus"
  },
  "expr": "histogram_quantile(0.95, sum by (le) (rate(http_request_duration_seconds_bucket{job=\"ecommerce-backend\"}[5m])))",
  "instant": true,
  "range": false
```

## Outcome and limits

EcommerceSlowAPI requires the estimate to exceed two seconds for ten minutes. A global percentile can hide one slow route. This threshold does not establish a contractual service objective.

[alerts.yml · L41–49](../../monitoring/alerts.yml#L41-L49)

```yaml
- alert: EcommerceSlowAPI
  expr: |
    histogram_quantile(
      0.95,
      sum by (le) (rate(http_request_duration_seconds_bucket{job="ecommerce-backend"}[5m]))
    ) > 2
  for: 10m
  labels:
    severity: warning
```

## Check it

[Verification source · alerts.test.yml](../../monitoring/alerts.test.yml)

Compare the dashboard query with the alert expression. Distinguish the five-minute calculation window from the ten-minute firing condition.

Related · [Can a fast checkout still oversell?](load-tests.md)

---

Previous · [How does monitoring notice a lost replica?](discovery.md)

Next · [Why does monitoring warn about a paid order?](missing-webhooks.md)
