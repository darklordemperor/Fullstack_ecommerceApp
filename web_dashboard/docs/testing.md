# Angular dashboard testing

The dashboard uses Angular's native Vitest unit-test builder with jsdom and V8
coverage. Tests are colocated with the production code they exercise.

## Commands

```bash
npm test -- --watch=false
npm run test:coverage
npm run e2e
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

Coverage and Playwright reports are generated artifacts and remain excluded
from Git.
