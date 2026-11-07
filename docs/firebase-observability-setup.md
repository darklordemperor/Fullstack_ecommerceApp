# Firebase observability activation

The Flutter app is wired for Firebase Analytics, Crashlytics, and Performance,
but checked-in environments keep collection disabled. This lets local and CI
builds work before a real Firebase project exists.

## One-time project registration

1. Replace the current `com.example...` Android application ID and iOS bundle
   ID with the final store identifiers before registering Firebase apps.
2. Create Android, iOS, and Web apps in the Firebase project.
3. Install the Firebase and FlutterFire CLIs, then run from `frontend`:

```bash
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=<firebase-project-id> --platforms=android,ios,web
```

Re-run `flutterfire configure` after adding Crashlytics or Performance. It adds
the Android product Gradle plugins needed for Crashlytics symbol upload and
Performance instrumentation. The generated `firebase_options.dart` is not
committed by this preparation because no real project identifiers exist yet;
copy its non-secret app identifiers into `env/prod.json` or the CI-generated
equivalent used with `--dart-define-from-file`.

## Production values

Set these fields and change `TELEMETRY_ENABLED` to `true`:

```json
{
  "TELEMETRY_ENABLED": "true",
  "FIREBASE_API_KEY": "<api key>",
  "FIREBASE_PROJECT_ID": "<project id>",
  "FIREBASE_MESSAGING_SENDER_ID": "<sender id>",
  "FIREBASE_ANDROID_APP_ID": "<android app id>",
  "FIREBASE_IOS_APP_ID": "<ios app id>",
  "FIREBASE_WEB_APP_ID": "<web app id>",
  "FIREBASE_AUTH_DOMAIN": "<project>.firebaseapp.com",
  "FIREBASE_STORAGE_BUCKET": "<project>.firebasestorage.app",
  "FIREBASE_MEASUREMENT_ID": "<web measurement id>",
  "FIREBASE_IOS_BUNDLE_ID": "<final iOS bundle id>"
}
```

Android and iOS use Crashlytics, Analytics, and Performance. Web uses Analytics
and Performance; Firebase Crashlytics does not provide a Flutter web runtime.
Checked-in Windows/Linux/macOS builds keep telemetry disabled.

## What is recorded

- Fatal Flutter/framework and uncaught asynchronous errors.
- Non-fatal API connectivity and 5xx failures with `request_id`, `trace_id`,
  normalized route, method, and status. Request bodies, tokens, query strings,
  and personal profile fields are excluded.
- Named screen views.
- API duration/status custom metrics.
- Commerce funnel events: `login`, `sign_up`, `view_item`, `add_to_cart`,
  `begin_checkout`, and `purchase`.

## Release validation

```bash
flutter build apk --release --dart-define-from-file=env/prod.json
flutter build appbundle --release --dart-define-from-file=env/prod.json
```

On macOS:

```bash
flutter build ipa --release --dart-define-from-file=env/prod.json
```

Before launch, create a controlled non-fatal test event and confirm it appears
in Crashlytics, confirm a `purchase` debug event in Analytics DebugView, and
confirm an `api_request` metric in Performance. Verify Android mapping-file and
iOS dSYM uploads in their release build logs. Remove any temporary crash button
before publishing.
