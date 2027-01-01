# Does a green widget test demonstrate native checkout?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Verification and delivery

Flutter CI separates formatting and analysis from the shopping journey.

```mermaid
flowchart TD
    A["Analyze and test"] --> B["Deterministic journey"]
    B --> C["Emulator harness"]
```

## Follow the implementation

The deterministic integration-tagged test excludes real-backend cases.

[frontend.yml · L39–46](../../.github/workflows/frontend.yml#L39-L46)

```yaml
    | xargs -0 -n 60 dart format --output=none --set-exit-if-changed
- run: dart analyze
- name: Android journey runner contracts
  run: bash scripts/test-real-backend-android.test.sh
- name: Unit and widget tests
  run: flutter test --exclude-tags integration
- name: Customer journey integration test
  run: flutter test --tags integration --exclude-tags real-backend
```

## Outcome and limits

The native driver needs disposable services and emulator setup. A stubbed orchestration test cannot demonstrate keyboard behavior or Thai rendering on Android. iOS uses its own manual workflow.

[frontend.yml · L69–75](../../.github/workflows/frontend.yml#L69-L75)

```yaml
    # 4 GB matches the local verification emulator.
    ram-size: 4096M
    heap-size: 576M
    working-directory: frontend
    script: bash scripts/test-real-backend-android.sh
- name: Collect disposable backend logs
  if: always()
```

## Check it

[Test coverage · customer_journey_app_test.dart](../../frontend/test/customer_journey_app_test.dart)

Compare tag exclusions with the native script invocation. Read the Android verification record before reusing prior device results.

Related · [How does a Thai product name display in English mode?](localization.md)

---

Previous · [Does a passing unit suite cover real database behavior?](backend-ci.md)

Next · [Can a green browser test coexist with API errors?](browser-tests.md)
