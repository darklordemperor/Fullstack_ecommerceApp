# What can block the dashboard build?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Verification and delivery

A dashboard change can pass tests but increase download cost.

```mermaid
flowchart TD
    A["Tests and coverage"] --> B["Build budgets"]
    B --> C["Review artifact"]
```

## Follow the implementation

The initial bundle warns at 500 kB and fails at 1 MB. Component styles have smaller 4 and 8 kB limits.

[angular.json · L33–42](../../web_dashboard/angular.json#L33-L42)

```json
{
  "type": "initial",
  "maximumWarning": "500kB",
  "maximumError": "1MB"
},
{
  "type": "anyComponentStyle",
  "maximumWarning": "4kB",
  "maximumError": "8kB"
}
```

## Outcome and limits

Coverage thresholds are 85 percent for each configured aggregate metric, allowing individual files to fall below that mark. Neither budget establishes accessible behavior.

[angular.json · L74–80](../../web_dashboard/angular.json#L74-L80)

```json
"coverageThresholds": {
  "perFile": false,
  "statements": 85,
  "branches": 85,
  "functions": 85,
  "lines": 85
},
```

## Check it

[Verification source · check-contrast.mjs](../../web_dashboard/tools/check-contrast.mjs)

Run `npm run test:coverage` and `npm run build` in web_dashboard. Compare the initial total with the budget and review `npm run check:contrast` separately.

Related · [Why can a dashboard count differ from the database total?](signals.md)

---

Previous · [Can a green browser test coexist with API errors?](browser-tests.md)

Next · [Which checks run when dependencies stay unchanged?](security-scans.md)
