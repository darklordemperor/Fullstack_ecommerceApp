# Angular dashboard architecture

The dashboard uses standalone Angular components, signals for local/application
state, and feature-first Clean Architecture. The root shell selects the admin
control plane or seller inventory dashboard from authenticated role state.
Auth, admin, and seller workflows have their own stores; NgRx is not included.

```text
src/app/
├── core/
│   ├── auth/                   # Token-only browser storage
│   ├── config/                 # Runtime API URL injection token
│   └── http/                   # HTTP envelope, errors, interceptor
├── shared/
│   └── domain/                 # Cross-feature framework-free models
├── features/
│   ├── auth/
│   │   ├── domain/
│   │   ├── data-access/
│   │   ├── application/        # Signal-based AuthStore
│   │   └── presentation/
│   ├── admin/
│   │   ├── domain/
│   │   ├── data-access/
│   │   ├── application/        # Component-scoped AdminDashboardStore
│   │   └── presentation/       # Shell plus focused standalone tab components
│   └── seller/
│       ├── domain/             # Inventory movement types
│       ├── data-access/        # Seller API service
│       ├── application/        # SellerDashboardStore
│       └── presentation/       # Seller inventory ledger
├── app.ts                      # Minimal feature-composition shell
└── app.config.ts               # Application providers
```

## Dependency rules

- `core` cannot import a feature.
- `shared/domain` is framework and feature independent.
- Feature `domain` code cannot import data access, application state, or UI.
- `data-access` may depend on domain/core/shared but not application or UI.
- `application` may coordinate data access and domain state but not presentation.
- A feature presentation cannot reach into another feature's internals.
- The root application shell is the only cross-feature composition point.
- Components are standalone and use `ChangeDetectionStrategy.OnPush`.
- Backend envelopes and DTOs are mapped at the HTTP/data-access boundary.

## Admin dashboard composition

`AdminDashboardStore` owns the admin workflow signals, API orchestration, and
mutations. It is provided by the dashboard shell, so every tab shares one state
instance and the state is destroyed when the authenticated dashboard leaves the
component tree. The shell owns navigation only and composes standalone users,
products, orders, and operations tabs. The operations tab further composes
monitoring/audit, coupon, support, refund, product-question, and flash-sale
panels. Templates use Angular control flow and stable identifiers for `@for`
tracking.

Run `npm run check:architecture` to enforce these rules.

## Seller inventory surface

`SellerDashboardComponent` provides its own `SellerDashboardStore`, loads the
approved seller's inventory movements and per-product restock-alert demand, and
resets state when logging out. The root `App` composes this feature alongside
auth and admin; the seller surface does not import admin feature internals. The
broader shopping and seller-management UI remains in Flutter.
