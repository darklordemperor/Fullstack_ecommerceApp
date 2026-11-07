# Project Agent Guide

Current project guide: [docs/project-overview.md](docs/project-overview.md).
Last source/status review: **2026-11-07**.

Use the shared instructions in `D:/agent-context-vault/AGENTS.md` and
`D:/agent-context-vault/context/CODING_STANDARDS.md` on this Windows machine.
Read applicable skills before changing their code areas.
This document describes the current repository; old flat Flutter folders,
`/api` URLs, and Go 1.23 descriptions are superseded.

## Purpose and applications

This is a multi-seller commerce marketplace with three application roots:

- `backend/`: Go/Gin API, MongoDB replica-set persistence, payment/refund adapters,
  inventory reservations, recovery workers, and operational controls.
- `frontend/`: localized EN/TH Flutter shopping app, seller tools, Flutter admin UI.
- `web_dashboard/`: Angular admin control plane and role-scoped seller inventory ledger.

The backend module declares Go 1.26.0 and selects go1.26.10.
Inspect manifests and lockfiles for dependency versions rather than guessing them.

## Ownership and dependency rules

Backend ownership is
`cmd/api -> internal/app -> adapters/application/domain`, with concrete wiring in
`internal/app/application.go` and lifecycle in `internal/app/app.go`.

- Domain: storage-neutral IDs/entities, errors, ports; no Gin/MongoDB/BSON concerns.
- Application: business workflows depend on domain and the standard library.
- Adapters: HTTP delivery, MongoDB persistence, payment/refund providers.
- Platform: config, logging, tracing, metrics.
- `internal/architecture` tests enforce dependency direction.
- Changes to endpoints require validation, tests, and `api/openapi.yaml` updates.

Flutter uses `lib/features/<feature>/{data,domain,presentation}`:

- `domain/entities`, `domain/repositories`, and optional `domain/usecases` hold
  feature contracts. `data/repositories` implements HTTP access.
- `presentation/providers`, `screens`, and `widgets` own feature state/UI.
- All providers use Riverpod annotations/code generation. Keep `.g.dart` outputs
  with their source; typed marketplace routes also have generated output.
- HTTP uses the shared Dio and `apiPayload<T>`; widgets dispatch provider actions.
- Secure storage holds auth tokens; session state drives router redirects.
- Shared infrastructure, telemetry, theme, settings, session and routing live in
  `lib/core`; translations and generated localizations live in `lib/l10n`.
- Read the active Flutter skill and run package-root `dart analyze` after Dart
  changes. Keep strict analysis and architecture tests intact.

Angular uses `features/{auth,admin,seller}/{domain,data-access,application,presentation}`:

- Core owns token storage, runtime API configuration and HTTP concerns.
- Signal stores coordinate features; standalone OnPush components render them.
- Root `app.ts` composes feature surfaces; do not couple feature internals.
- Run `npm run check:architecture` and keep colocated tests with source.

## Contracts that must survive changes

- Business API prefix is `/api/v1`. Operational health/metrics and public landing/
  association routes live outside it.
- Errors carry `error`, `code`, `request_id`, and `trace_id`; validation errors may
  contain a field-message map. Preserve client envelope handling.
- Seller access requires role plus approval. Admin creation additionally requires
  `admin_manager`. Public marketplace links are an intentional Flutter routing exception.
- Checkout creates durable pending orders and transactional stock reservations.
  Do not replace checkout with a cart-clear operation.
- Payment success comes from verified provider events, not a client callback.
  Production rejects the development mock provider.
- Preserve idempotency keys, webhook receipts, reservation release semantics,
  inventory-ledger writes, and leased refund reconciliation.
- Keep `backend/.env`, signing files, credentials, binaries and coverage artifacts
  out of staging. Preserve local files when removing tracked secret/config files.

## Commands and verification boundaries

From `backend/`: `go test ./...`, `go vet ./...`, `go build ./...`;
`./scripts/test-integration.ps1` runs the disposable MongoDB suite.

From `frontend/`: `dart analyze`, `flutter test --exclude-tags integration`,
`flutter test --tags integration --exclude-tags real-backend`.

From `web_dashboard/`: `npm run check:architecture`, `npm run check:types`,
`npm run test:coverage`, `npm run build`, `npm run e2e:ci`.

[The project guide](docs/project-overview.md#verification-and-current-results)
has the opt-in real-backend commands and the locally verified results.
Do not claim Stripe external execution, signed releases, iOS, or production
readiness from passing mock/backend/client tests.

Normal local API: `http://localhost:8080/api/v1`; Android emulator host:
`http://10.0.2.2:8080/api/v1`. Disposable E2E uses API port `18080`.
The environment example's host Mongo URI needs the service address when the API
runs inside Compose. Do not overwrite an existing local environment file.

The seven implementation commits were explicitly approved and created locally.
A request to edit or document the project does not authorize additional commits,
a push, or a pull request; obtain explicit authorization for those actions.
