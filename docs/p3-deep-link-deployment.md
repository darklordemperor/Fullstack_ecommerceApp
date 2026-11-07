# P3.4 Product and Seller Deep-Link Deployment

The application and backend now support these canonical HTTPS links:

- `https://<marketplace-domain>/products/<product-id>`
- `https://<marketplace-domain>/sellers/<seller-id-or-slug>`

Flutter treats both routes as public, so a logged-out cold start does not bounce
through login. Product and seller routes record `marketplace_deep_link_open`
with the resource, resource ID, and UTM attribution when a shared URL contains
`utm_source`. Ordinary in-app navigation is not miscounted as a deep-link open.

The identifiers and domains committed to this repository are deliberately
placeholders. Production release configuration fails closed until real values
are supplied.

## Required production values

Backend:

```dotenv
MARKETPLACE_BASE_URL=https://shop.example.org
ANDROID_APP_ID=com.company.shopapp
ANDROID_SHA256_CERT_FINGERPRINTS=AA:BB:...,CC:DD:...
APPLE_APP_ID=TEAMID.com.company.shopapp
```

Flutter:

- Set `APP_SHARE_BASE_URL` in `frontend/env/prod.json`.
- Android: pass `MARKETPLACE_LINK_HOST` and `ANDROID_APP_ID` as Gradle
  properties or environment variables.
- iOS: set `MARKETPLACE_LINK_HOST` in the release xcconfig used by CI and set
  the production bundle ID/team in Xcode signing.

Never put signing passwords, private keys, or Firebase service credentials in
these files.

## Hosting and reverse proxy

The marketplace origin must route the following paths to the Go backend:

| Path | Purpose |
| --- | --- |
| `/.well-known/assetlinks.json` | Android Digital Asset Links |
| `/.well-known/apple-app-site-association` | iOS association file |
| `/apple-app-site-association` | iOS root fallback |
| `/products/*` | Product Open Graph/SEO fallback |
| `/sellers/*` | Seller Open Graph/SEO fallback |

Do not redirect these paths to another hostname. The backend generates
association JSON from production configuration and returns product/seller HTML
with canonical URL, description, and Open Graph metadata. Deleted or suspended
targets return a non-cacheable 404 page. Dependency failures return a
non-cacheable 500 page containing a safe trace/request reference that support
can search in backend logs and traces.

Example nginx routing:

```nginx
location ~ ^/(\.well-known/assetlinks\.json|\.well-known/apple-app-site-association|apple-app-site-association)$ {
    proxy_pass http://backend:8080;
}

location ~ ^/(products|sellers)/ {
    proxy_pass http://backend:8080;
}
```

Keep the API gateway’s `X-Request-ID` and W3C `traceparent` headers intact.

## Android App Links

`frontend/android/app/src/main/AndroidManifest.xml` contains an
`android:autoVerify="true"` HTTPS intent filter for `/products/` and
`/sellers/`. The host and application ID come from Gradle configuration.

Use the certificate fingerprint for the certificate that signs the build users
actually install. With Play App Signing, include the Play app-signing
certificate, not only the local upload certificate.

Verify the deployed association file and a physical device:

```bash
curl -i https://<marketplace-domain>/.well-known/assetlinks.json
adb shell pm verify-app-links --re-verify <production-application-id>
adb shell pm get-app-links <production-application-id>
adb shell am force-stop <production-application-id>
adb shell am start -W -a android.intent.action.VIEW \
  -c android.intent.category.BROWSABLE \
  -d "https://<marketplace-domain>/products/<real-product-id>"
adb shell am start -W -a android.intent.action.VIEW \
  -c android.intent.category.BROWSABLE \
  -d "https://<marketplace-domain>/sellers/<real-seller-slug>"
```

## iOS Universal Links

`frontend/ios/Runner/Runner.entitlements` contains:

```text
applinks:$(MARKETPLACE_LINK_HOST)
```

The Runner target points to this entitlements file and Flutter deep-link
handling is enabled in `Info.plist`. Verify the production bundle ID and Apple
Team ID match `APPLE_APP_ID` exactly.

Build and validate on macOS and a physical iOS device. Reinstall the app after
changing the association configuration because iOS retrieves association data
during installation/update.

## Release and acceptance matrix

Automated unit/router tests cover canonical URL generation, public auth
redirects, URL encoding, and attribution parameters. OS ownership and lifecycle
behavior still require real devices.

Run:

```bash
cd frontend
flutter test
flutter build web --release --dart-define-from-file=env/prod.json
flutter build appbundle --release --dart-define-from-file=env/prod.json \
  -PMARKETPLACE_LINK_HOST=<marketplace-domain> \
  -PANDROID_APP_ID=<production-application-id>
```

On macOS:

```bash
cd frontend
flutter build ipa --release --dart-define-from-file=env/prod.json
```

Test both product and seller links in this matrix:

| State | Installed app | Expected result |
| --- | --- | --- |
| App terminated | Yes | Cold start at exact target |
| App backgrounded | Yes | Resume at exact target |
| App foregrounded | Yes | Warm navigation to exact target |
| Logged out | Yes | Public target opens; follow waits for sign-in |
| App absent | No | SEO web fallback opens |
| Target deleted/seller suspended | Either | Stable non-cacheable unavailable page |
| Backend dependency unavailable | Either | Traceable 500 with support reference |

Also confirm `marketplace_deep_link_open` reaches Analytics for shared links and
that the same trace/request reference appears in client telemetry, response
headers, structured logs, and the trace backend.
