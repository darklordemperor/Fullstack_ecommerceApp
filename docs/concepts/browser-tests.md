# Can a green browser test coexist with API errors?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Verification and delivery

A dashboard can render its main controls against intercepted responses while an auxiliary panel fails.

```mermaid
flowchart TD
    A["Chromium smoke tests"] --> B["Isolated API"]
    B --> C["Opt-in real journey"]
```

## Follow the implementation

CI runs the browser smoke suite before starting a separate backend fixture.

[angular.yml · L42–52](../../.github/workflows/angular.yml#L42-L52)

```yaml
  run: npx playwright install --with-deps chromium
- name: Browser smoke test
  run: npm run e2e:ci
- name: Start disposable real backend
  working-directory: .
  run: docker compose -p ecommerce-e2e -f testdata/docker-compose.e2e.yml up -d --build --wait
- name: Real-backend browser journey
  env:
    E2E_REAL_BACKEND: '1'
    PLAYWRIGHT_API_BASE_URL: http://127.0.0.1:18080/api/v1
  run: npm run e2e:real
```

## Outcome and limits

The real journey opts in explicitly and uses API port 18080. The smoke suite alone cannot establish persistence. Inspect unexpected panel errors even if the tested controls pass.

[playwright.config.ts · L10–21](../../web_dashboard/playwright.config.ts#L10-L21)

```typescript
use: {
  baseURL: process.env['PLAYWRIGHT_BASE_URL'] ?? 'http://127.0.0.1:14200',
  trace: 'retain-on-failure',
  screenshot: 'only-on-failure',
  video: 'retain-on-failure',
},
projects: [
  {
    name: 'chromium',
    use: { ...devices['Desktop Chrome'] },
  },
],
```

## Check it

[Test coverage · admin-dashboard.spec.ts](../../web_dashboard/e2e/admin-dashboard.spec.ts)

Run `npm run e2e:ci` in web_dashboard with E2E_REAL_BACKEND unset against the local test server. Expect the opt-in journey to skip.

Related · [How does a seller see a different dashboard from an admin?](dashboard.md)

---

Previous · [Does a green widget test demonstrate native checkout?](flutter-ci.md)

Next · [What can block the dashboard build?](quality-gates.md)
