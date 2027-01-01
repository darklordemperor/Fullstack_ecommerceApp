# Which checks run when dependencies stay unchanged?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Verification and delivery

The security workflow runs on main pushes, pull requests, manual dispatch and a Monday schedule.

```mermaid
flowchart TD
    A["Push PR or schedule"] --> B["History and API image"]
    B --> C["Periodic service report"]
```

## Follow the implementation

Gitleaks checks history and Grype examines the API image.

[security.yml · L3–10](../../.github/workflows/security.yml#L3-L10)

```yaml
on:
  push:
    branches: [main]
  pull_request:
  schedule:
    # New holes are found in unchanged images too: every Monday.
    - cron: '0 1 * * 1'
  workflow_dispatch:
```

## Outcome and limits

Service images get a separate scheduled or manual report. A passing ordinary pull request cannot demonstrate that this report ran. Dependency checks also live in the individual application workflows.

[security.yml · L31–37](../../.github/workflows/security.yml#L31-L37)

```yaml
# MongoDB, Redis, nginx and the monitoring images: a report to read.
service-images:
  if: github.event_name == 'schedule' || github.event_name == 'workflow_dispatch'
  runs-on: ubuntu-latest
  steps:
    - uses: actions/checkout@v4
    - run: bash scripts/security-scan.sh services
```

## Check it

[Verification source · security-scan.sh](../../scripts/security-scan.sh)

Inspect scripts/security-scan.sh for the fixed high-severity image gate and compare the service job condition. No scanner output or credentials are needed.

Related · [Does the runtime carry the compiler?](container-image.md)

---

Previous · [What can block the dashboard build?](quality-gates.md)

Next · [Can a fast checkout still oversell?](load-tests.md)
