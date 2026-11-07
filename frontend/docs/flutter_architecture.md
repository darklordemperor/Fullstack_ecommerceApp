# Flutter architecture

The Flutter application uses feature-first Clean Architecture. Each feature owns
its data, domain, and presentation code instead of sharing feature internals
through global folders.

```text
lib/
├── core/                         # Cross-cutting platform and application code
└── features/
    └── <feature>/
        ├── data/
        │   └── repositories/     # API-backed contract implementations
        ├── domain/
        │   ├── entities/         # Business data and value types
        │   ├── repositories/     # Framework-independent contracts
        │   └── usecases/         # Reusable business operations
        └── presentation/
            ├── providers/        # Riverpod state and dependency composition
            ├── screens/          # Routed pages
            └── widgets/          # Feature-owned reusable UI
```

Features that contain only UI composition, such as `home` and `profile`, may
start with only a `presentation` layer. Add `domain` or `data` only when the
feature gains business rules or infrastructure of its own.

## Dependency rule

- `domain` is framework-independent and cannot import `data`, `presentation`,
  Flutter, Dio, GoRouter, or Riverpod.
- `data` may depend on domain contracts and entities, but cannot import
  presentation code.
- `presentation` may depend on domain contracts and receives implementations
  through generated Riverpod providers.
- Cross-feature access uses public domain types or provider APIs. A feature must
  not reach into another feature's data implementation.
- All providers use `riverpod_annotation` code generation. Manual legacy
  `Provider`, `FutureProvider`, and `NotifierProvider` declarations are not used.

The architecture test under `test/architecture` enforces the dependency rule
and prevents the former `model`, `provider`, `screen`, and `widget` folders from
returning at a feature root.
