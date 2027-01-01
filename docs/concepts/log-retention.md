# Why can last month's incident be missing from Grafana?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Observability

Alloy discovers selected Docker containers and forwards log lines to Loki.

```mermaid
flowchart TD
    A["Selected containers"] --> B["Alloy processing"]
    B --> C["Loki retention"]
```

## Follow the implementation

The processing stage extracts JSON fields such as level and correlation IDs.

[config.alloy · L42–56](../../monitoring/alloy/config.alloy#L42-L56)

```hcl
loki.source.docker "ecommerce" {
	host       = "unix:///var/run/docker.sock"
	targets    = discovery.relabel.ecommerce.output
	forward_to = [loki.process.backend_json.receiver]
}

loki.process "backend_json" {
	forward_to = [loki.write.loki.receiver]

	// Lines that are not JSON (nginx, Redis) pass through unchanged.
	stage.json {
		expressions = {
			level      = "level",
			request_id = "request_id",
			trace_id   = "trace_id",
```

## Outcome and limits

The configured retention is 336 hours, or 14 days. Container selection and retention both limit what can be found. A missing line does not prove that a request never happened.

[loki.yml · L35–42](../../monitoring/loki/loki.yml#L35-L42)

```yaml
limits_config:
  retention_period: 336h
  allow_structured_metadata: true

compactor:
  working_directory: /loki/compactor
  retention_enabled: true
  delete_request_store: filesystem
```

## Check it

[Verification source · check.sh](../../monitoring/check.sh)

Compare the discovery filters above the source with the retention setting. Check the time picker before searching by request ID in the monitoring runbook.

Related · [How can an operator follow one failed request?](request-logs.md)

---

Previous · [How can an operator follow one failed request?](request-logs.md)

Next · [Why is a trace ID missing in Jaeger?](trace-sampling.md)
