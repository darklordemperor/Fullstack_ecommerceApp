# Operations Dashboard

Angular + Tailwind operations dashboard for the e-commerce backend. Admins get
reservation monitoring and platform controls; sellers get a role-scoped
inventory movement ledger.

## Run

Start backend and MongoDB first from the repo root:

```bash
docker compose up --build -d
```

Then run the dashboard:

```bash
cd web_dashboard
npm ci
npm start
```

Dashboard URL:

```text
http://localhost:4200
```

Backend API:

```text
http://localhost:8080/api/v1
```

Demo dashboard logins are available only when `SEED_DEMO_DATA=true`:

```text
admin@example.com
abc12345

seller@example.com
abc12345
```

## Checks

```bash
npm run check:architecture
npm run check:types
npm run build
npm test -- --watch=false
npm run test:coverage
npm run e2e
```

The feature-first dependency rules and folder layout are documented in
[`docs/architecture.md`](docs/architecture.md).

Coverage includes all production TypeScript under `src/app`, generates text,
JSON summary, and HTML reports under `coverage/`, and enforces 85% minimums for
statements, branches, functions, and lines. See
[`docs/testing.md`](docs/testing.md) for the testing strategy.

The Playwright smoke/responsive suite starts the Angular dev server automatically
and intercepts the backend API with deterministic responses. It checks widths
320–1440, navigation visibility, labels, logout and page overflow. Install its Chromium
runtime once with `npx playwright install chromium` before the first local run.

The opt-in real-backend journey is separate: it verifies admin authentication,
a user-ban change persisted by the API, cleanup/unban, and logout. It passed
locally on 2026-11-07. Fixture commands and the wider project purpose/status are
in [the project guide](../docs/project-overview.md).
