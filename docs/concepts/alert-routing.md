# Why did several alerts produce fewer messages?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Observability

Alertmanager groups by alert name with a 30-second initial wait.

```mermaid
flowchart TD
    A["Firing rules"] --> B["Group and inhibit"]
    B --> C["Local mailbox"]
```

## Follow the implementation

Ordinary repeats use 12 hours and critical repeats use one hour. The checked-in receiver sends to local Mailpit.

[alertmanager.yml · L19–29](../../monitoring/alertmanager/alertmanager.yml#L19-L29)

```yaml
route:
  receiver: team
  # One message per problem, not one per instance.
  group_by: [alertname]
  group_wait: 30s
  group_interval: 5m
  repeat_interval: 12h
  routes:
    - matchers: [severity="critical"]
      receiver: team
      repeat_interval: 1h
```

## Outcome and limits

When the backend is down, dependent instance, latency and error alerts can be suppressed. A locally visible message does not establish external paging.

[alertmanager.yml · L31–34](../../monitoring/alertmanager/alertmanager.yml#L31-L34)

```yaml
# When the whole API is down, the alerts that follow from it stay quiet.
inhibit_rules:
  - source_matchers: [alertname="EcommerceBackendDown"]
    target_matchers: [alertname=~"EcommerceInstanceUnreachable|EcommerceSlowAPI|EcommerceHighServerErrorRate"]
```

## Check it

[Verification source · alert-drill.mjs](../../monitoring/alert-drill.mjs)

Compare the source alert with the three target names. Inspect the receiver configuration without sending mail.

Related · [How does monitoring notice a lost replica?](discovery.md)

---

Previous · [Why does monitoring warn about a paid order?](missing-webhooks.md)

Next · [What must a checkout client send?](api-contract.md)
