# Angular dashboard testing

The dashboard uses Angular's native Vitest unit-test builder with jsdom and V8
coverage. Tests are colocated with the production code they exercise.

## Commands

```bash
npm test -- --watch=false
npm run test:coverage
npm run e2e
npm run check:architecture
npm run check:types
npm run build
```

The coverage command instruments every production TypeScript file under
`src/app`, excluding test files. It writes an interactive HTML report to
`coverage/index.html` and machine-readable totals to
`coverage/coverage-summary.json`.

The build fails when aggregate statements, branches, functions, or lines fall
below 85%. Per-file thresholds are intentionally not enabled because standalone
Angular composition files can contain little executable logic; their behavior
is exercised through component integration tests instead.

## Test boundaries

- Domain helpers use direct unit tests.
- API services use `HttpTestingController` to verify methods, URLs, parameters,
  request bodies, and response unwrapping.
- Signal stores use deterministic service fakes and assert public state changes.
- Standalone components are tested through rendered output and user-visible
  composition behavior.
- Browser storage and HTTP interceptors have focused boundary tests.
- Playwright runs the admin login and operations smoke path in Chromium while
  deterministic API interception verifies authenticated requests and mutation
  payloads.

## Browser suites

`e2e/admin-dashboard.spec.ts` includes the operations smoke and responsive
viewport cases at widths 320, 390, 768, 1024 and 1440. The cases check page
overflow, accessible field labels, logout access and mobile navigation above
the fold. API interception makes these deterministic UI checks; it does not
prove backend persistence.

`e2e/real-backend.spec.ts` is opt-in. It authenticates an admin, changes the demo
customer's ban state through the UI, verifies persistence through the API,
restores the customer's state and logs out.

From the repository root, start the disposable fixture:

~~~powershell
docker compose -p ecommerce-e2e -f testdata/docker-compose.e2e.yml up -d --build --wait
~~~

From `web_dashboard/`:

~~~powershell
$env:E2E_REAL_BACKEND = '1'
$env:PLAYWRIGHT_API_BASE_URL = 'http://127.0.0.1:18080/api/v1'
npm run e2e:real
~~~

Playwright starts the Angular server on port 14200 automatically, as configured
in `playwright.config.ts`. Install Chromium once with
`npx playwright install chromium`. After testing, clear the temporary environment
variables in that shell and, from the repository root, stop only the disposable
fixture:

~~~powershell
docker compose -p ecommerce-e2e -f testdata/docker-compose.e2e.yml down --volumes
~~~

## Latest local results — 2026-11-07

Architecture/types/build passed; 16 unit-test files / 52 tests passed.
Coverage was 91.13% statements, 87.97% branches, 86.54% functions and 90.87% lines.
The intercepted browser run passed six tests and skipped one opt-in real-backend
case. A separate real-backend run passed the persisted ban/unban journey.
These are local results, not a remote CI run or production release sign-off.

Coverage and Playwright reports are generated artifacts and remain excluded
from Git.
