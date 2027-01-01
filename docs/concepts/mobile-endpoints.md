# Why can the emulator reach a server that the browser cannot?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client integration and release

Android emulator development starts with the host bridge at 10.0.2.2.

```mermaid
flowchart TD
    A{"Explicit build URL?"} -->|Yes| B["Validate configured URL"]
    A -->|No| C{"Development build?"}
    C -->|Yes| D["Use platform candidates"]
    C -->|No| E["Require configuration"]
```

## Follow the implementation

Flutter web uses localhost. An explicit build URL replaces the candidate list and removes the normal development fallback.

[api_constants.dart · L18–28](../../frontend/lib/core/constants/api_constants.dart#L18-L28)

```dart
static List<String> get candidateBaseUrls {
  if (EnvConfig.configuredBaseUrl.isNotEmpty) {
    final configured = _withoutTrailingSlash(EnvConfig.configuredBaseUrl);
    if (EnvConfig.isProd &&
        (!configured.startsWith('https://') || configured.contains('.example.com'))) {
      throw StateError(
        'Production API_BASE_URL must be a real HTTPS endpoint, not a placeholder.',
      );
    }
    return [configured];
  }
```

## Outcome and limits

Staging and production require configuration. Production rejects insecure URLs and the checked placeholder. A successful compilation does not prove that startup will accept a supplied URL.

[api_constants.dart · L29–41](../../frontend/lib/core/constants/api_constants.dart#L29-L41)

```dart
// Staging/prod builds must never fall back to developer-machine hosts.
if (EnvConfig.current != .dev) {
  throw StateError(
    'API_BASE_URL must be provided for ${EnvConfig.current.name} builds '
    '(use --dart-define-from-file=env/${EnvConfig.current.name}.json).',
  );
}
if (kIsWeb) return const ['http://localhost:8080/api/v1'];

return switch (defaultTargetPlatform) {
  .android => const [
    'http://10.0.2.2:8080/api/v1',
    'http://127.0.0.1:8080/api/v1',
```

## Check it

Compare the single configured return value with the development branch. Inspect env_config_test.dart in frontend/test without loading any private build settings.

Related · [Why does the host database URL fail in a container?](compose.md)

---

Previous · [Will a narrow screen still have usable controls?](accessibility.md)

Next · [Does every app session appear in Firebase?](mobile-telemetry.md)
