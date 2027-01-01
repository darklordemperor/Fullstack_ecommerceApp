# Does a successful mobile build put the app in a store?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client integration and release

The Android release workflow can run manually or on a version tag.

```mermaid
flowchart TD
    A["Workflow trigger"] -->|Android| B["Build signed bundle"]
    B --> C["Verify signature"]
    A -->|iOS manual| D["Compile unsigned app"]
    D --> E["Check bundled framework"]
```

## Follow the implementation

It uses supplied signing material, obfuscates the app and splits debugging data. Signature verification checks the resulting bundle.

[android-release.yml · L121–132](../../.github/workflows/android-release.yml#L121-L132)

```yaml
- name: Build signed app bundle
  run: |
    flutter build appbundle --release \
      --dart-define-from-file="$RUNNER_TEMP/release.json" \
      --build-number=${{ github.run_number }} \
      --obfuscate --split-debug-info=build/debug-info

- name: Verify the bundle signature
  run: |
    bundle=build/app/outputs/bundle/release/app-release.aab
    jarsigner -verify "$bundle" | tee "$RUNNER_TEMP/verify.txt"
    grep -q "jar verified" "$RUNNER_TEMP/verify.txt"
```

## Outcome and limits

The manual macOS workflow compiles iOS without signing. Neither result proves store publication. Preserve symbols privately for release troubleshooting. This documentation review started neither workflow.

[ios.yml · L33–36](../../.github/workflows/ios.yml#L33-L36)

```yaml
- name: Build without signing
  run: >-
    flutter build ios --release --no-codesign
    --dart-define=APP_ENV=prod
```

## Check it

Read the trigger and artifact steps around the snippets. Compare signature verification with the existence checks in the iOS workflow.

Related · [Does a green widget test demonstrate native checkout?](flutter-ci.md)

---

Previous · [Does every app session appear in Firebase?](mobile-telemetry.md)

Next · [Walkthrough index](../concepts.md#guide-index)
