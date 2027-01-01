# Android shopping verification — 2026-11-07

Baseline: local UI/documentation commit `e4a95ff`. This follow-up changes no API
contracts or dependencies. This Android follow-up was left local and uncommitted
at the end of verification; it was committed on 2026-11-30 as `9d2bb04`.

## Environment and checks

Pixel 10 Pro XL, Android API 36, 1344 × 2992 pixels at density 480.
The disposable `ecommerce-e2e` Compose project supplies a MongoDB replica set
and Go API on port 18080; Android uses `http://10.0.2.2:18080/api/v1`.
Payments use the development mock provider with real HTTP, repositories,
reservation/confirmation logic and database persistence.

The run uses a unique UI-registered customer and a unique seller-created product.
Normal-size English authentication is checked separately. The shopping journey
uses Thai with Android `font_scale=2.0`, and asserts native keyboard insets during
registration and checkout. Screenshots capture Flutter content, excluding native
IME pixels. The harness constructs production `ShopApp` with real providers;
production `main.dart` and Firebase bootstrap are outside this harness.

The shopping test checks:

1. Registration, authenticated `/users/me`, product discovery and cart updates.
2. Checkout disabled with no selected line.
3. Cart quantity two with seller stock reduced from three to one: rejection,
   no order created, cart preserved, stock unchanged.
4. Stock restored to three: retry creates exactly one paid order for two units
   at 1,290 baht, total 258,000 satang, stock one, and empty cart.
5. History/detail navigation, logout, login to the new account, persisted history,
   and final logout with token cleanup.

Independent API reads verify remote state. Missed UI hit tests and Flutter layout
exceptions fail the native test.

## Final results

- English native authentication baseline: passed.
- Complete Thai native shopping journey at font scale 2.0: passed, including
  native keyboard insets, stock rejection/retry, persisted history after login,
  drawer closure on return and final logout.
- Package-root `dart analyze`: no issues, with both analyzer plugins active.
- Full Flutter suite: 205 tests passed, including the deterministic customer
  journey, 84 screen/viewport cases, scrolled catalog footers and two localized
  stock-error checks.
- No Flutter layout exception or missed UI hit test in the final native run.
- Emulator font scale restored to 1.0 and hardware-keyboard IME setting to 0;
  the task-started emulator and app stopped. Disposable Compose services/data
  removed. Unrelated containers were preserved.
- No commit, push, dependency upgrade, API change or external Stripe execution.

Host artifacts include `registration-keyboard.png`, `checkout-keyboard.png`,
`paid-order.png`, `order-history.png`, the driver result, and final logs. Earlier
failed iterations were used for diagnosis; the results above describe the final
run. Screenshots are supporting evidence, not substitutes for behavior/API checks.

## Defects corrected

| Trigger | Cause | Fix |
| --- | --- | --- |
| Large text in catalog footer | Unconstrained page-count text between arrow buttons | Constrain and wrap the text |
| Checkout stock rejection | Every Dio exception fell through to a connection message | Actionable EN/TH stock copy with trace reference |
| Successful retry | Old error snackbar survived route navigation | Clear prior checkout notifications on success |
| Long shop names, prices and translated statuses | Trailing ListTile content/fixed rows consumed available width | Wrap/stack order headers, history, items and reservation lines |
| Returning from a drawer destination | Navigation pushed a page while the drawer stayed open underneath | Close the mobile drawer on selection; preserve the desktop sidebar |

Stock copy recognizes the current HTTP 400 error message
`quantity is greater than available stock`. The backend currently uses its
generic `BAD_REQUEST` code for this domain error.

## Reproduce

The canonical runner is `frontend/scripts/test-real-backend-android.sh` (see
below): it also runs English auth, sets `E2E_MAILBOX_URL`, and grants
`READ_MEDIA_IMAGES` once `flutter drive` has installed the app, which the
profile-photo step requires. The PowerShell recipe below does not grant that
permission, so it stops at the photo step unless you grant it by hand
(`adb shell pm grant com.example.ecommerce_frontend android.permission.READ_MEDIA_IMAGES`
after the install). On Windows, the script runs from Git Bash with
`JAVA_TOOL_OPTIONS` pointing at the socket directory below.

Start an emulator and confirm its ID with `flutter devices`. From the repo root:

~~~powershell
docker compose -p ecommerce-e2e -f testdata/docker-compose.e2e.yml up -d --build --wait
~~~

From `frontend/`, with `emulator-5554` replaced if needed:

~~~powershell
$savedFontScale = adb -s emulator-5554 shell settings get system font_scale
$savedImeSetting = adb -s emulator-5554 shell settings get secure show_ime_with_hard_keyboard
$savedJavaOptions = $env:JAVA_TOOL_OPTIONS
$savedEvidenceDirectory = $env:E2E_ARTIFACT_DIR
$socketDirectory = Join-Path (Resolve-Path ../.git).Path 'java-sockets'
New-Item -ItemType Directory -Path $socketDirectory -Force | Out-Null
$env:JAVA_TOOL_OPTIONS = ($savedJavaOptions + " -Djdk.net.unixdomain.tmpdir=$socketDirectory").Trim()
$env:E2E_ARTIFACT_DIR = Join-Path $env:TEMP 'ecommerce-android-shopping'
try {
  adb -s emulator-5554 shell settings put system font_scale 2.0
  adb -s emulator-5554 shell settings put secure show_ime_with_hard_keyboard 1
  flutter drive -d emulator-5554 --driver=test_driver/shopping_driver.dart --target=integration_test/real_backend_shopping_test.dart --dart-define=API_BASE_URL=http://10.0.2.2:18080/api/v1 --dart-define=E2E_DISPOSABLE=true --dart-define=E2E_LANGUAGE=th --dart-define=E2E_MAILBOX_URL=http://10.0.2.2:18025
  if ($LASTEXITCODE -ne 0) { throw 'Android shopping test failed.' }
} finally {
  adb -s emulator-5554 shell settings put system font_scale $savedFontScale
  if ($savedImeSetting.Trim() -eq 'null') {
    adb -s emulator-5554 shell settings delete secure show_ime_with_hard_keyboard
  } else {
    adb -s emulator-5554 shell settings put secure show_ime_with_hard_keyboard $savedImeSetting
  }
  adb -s emulator-5554 shell am force-stop com.example.ecommerce_frontend
  $env:JAVA_TOOL_OPTIONS = $savedJavaOptions
  $env:E2E_ARTIFACT_DIR = $savedEvidenceDirectory
  docker compose -p ecommerce-e2e -f ../testdata/docker-compose.e2e.yml down --volumes
}
~~~

Cleanup targets only the disposable project, removing its customer, product and
orders with the isolated database. Stop an emulator only if this run started it.
The Java override addresses the previously reproduced Windows socket issue.
Linked worktrees must resolve a writable Git directory instead of assuming
`.git` is a directory. For English shopping, use font scale 1.0 and
`--dart-define=E2E_LANGUAGE=en`. The explicit disposable guard is required.

## Source and change manifest

- Native test and screenshot export: `frontend/integration_test/real_backend_shopping_test.dart`,
  `frontend/test_driver/shopping_driver.dart` and `core/testing/app_widget_keys.dart`.
- UI fixes: `core/widget/app_ui.dart`, home/checkout/order presentation screens,
  `order/presentation/widgets/checkout_reservation_status_card.dart`.
- Localization: EN/TH ARB and three generated localization files.
- Regression tests: `checkout_error_message_test.dart`, `ui_responsive_test.dart`,
  `remaining_screens_responsive_test.dart` and `helpers/responsive_fixtures.dart`.
- Documentation: this record and `docs/project-overview.md`.

The abbreviated Flutter paths above are under `frontend/lib/` or `frontend/test/`.
Owning contracts inspected: backend OpenAPI, domain errors/HTTP error mapping,
Flutter cart/order repositories and providers, existing real-backend auth test,
shared Compose fixture, and installed Flutter integration-test APIs.

External Stripe payments/refunds, physical devices, iOS, signed releases,
Firebase bootstrap and production deployment remain outside this run.
The existing Android NDK/Gradle/Kotlin support warnings remain.
The API 36 results above came from the local emulator. The subsequently updated
frontend CI definition now configures English authentication and this Thai
shopping/native 200% font-scale scenario on API 35. No remote workflow run has
been performed for this change.

## CI orchestration

The workflow runs package-root `dart analyze`, unit/widget and deterministic
journey tests, then starts the same disposable Compose fixture. Within the
emulator action it invokes, from `frontend/`:

~~~bash
E2E_ARTIFACT_DIR=/absolute/path/to/evidence bash scripts/test-real-backend-android.sh
~~~

`EMULATOR_PORT` defaults to 5554 and is supplied by the emulator action in CI.
The runner uses the fixed disposable API URL `http://10.0.2.2:18080/api/v1`.
It saves native font/IME settings, runs auth at font scale 1.0, then enables
font scale 2.0 and the native IME for Thai shopping. The existing host driver
receives `E2E_ARTIFACT_DIR`; the target receives the explicit disposable guard.
An exit trap captures logcat, restores settings and force-stops the app while
preserving a failing test's exit status through the `tee` log pipelines.

The workflow collects Compose logs before teardown and uploads the evidence
directory as `android-shopping-evidence` on success or failure, retained for
seven days. Screenshots and `result.json` are available only if the driver got
far enough to produce them. Test logs/logcat support earlier-failure diagnosis.

Run `bash scripts/test-real-backend-android.test.sh` from `frontend/` to check
orchestration without an emulator. Command stubs exercise successful execution,
auth failure (shopping skipped), shopping failure, custom emulator port, quoted
artifact paths, exact fixture/driver flags, log files, and restoration of both
unset and existing IME settings. These contract checks do not prove native UI or
backend behavior; the real journeys provide that evidence separately.

### CI follow-up validation on 2026-11-07

- Package-root `dart analyze`: no issues; existing plugin wiring was preserved.
- `bash -n` for both runner scripts: passed. All three command-stub scenarios
  passed, including preservation of exit code 23 through the logging pipelines.
- `actionlint` v1.7.7: updated frontend workflow passed (ShellCheck integration
  disabled because the local executable was unavailable).
- The exact `scripts/test-real-backend-android.sh` runner passed under Git Bash
  on the local API 36 emulator: English auth, then the full Thai shopping journey
  at native font scale 2.0 with keyboard assertions and real API state checks.
  Screenshot/result/log export completed. This is not an API 35 Linux CI result.
- Runner cleanup restored font scale 1.0 and IME setting 0 and stopped the app;
  the task-created emulator and disposable Compose services/volumes were then
  stopped/removed. Other project containers were left running.
- The first local shopping attempt timed out waiting for the native keyboard.
  `dumpsys window` showed an Android System UI ANR dialog holding window focus.
  After a cold boot without loading a snapshot, using 4096 MB emulator memory,
  the full runner passed without app/test changes or manual UI intervention.
  The failed attempt's logs were retained separately from the successful rerun.
- Local documentation links and `git diff --check` passed. Existing application
  edits were preserved; no dependency upgrade, commit, push or remote CI run.

Full unit/widget suites were not rerun for this CI-only change; their earlier
results above remain separate. The workflow continues to run those suites.

## Rerun after the account, privacy and order work — 2026-12-01

The work committed since `9d2bb04` (address book, emailed codes, account
deletion, privacy consent, unpaid-order cancel/pay-again and expiry intent
cancellation) had no native evidence, and it broke both harnesses before this
rerun:

| Trigger | Cause | Fix |
| --- | --- | --- |
| UI registration could not submit | Registration now requires the privacy-policy checkbox | The shopping harness ticks it and asserts `/users/me` records `privacy_policy` granted at the current version |
| Auth and shopping timed out finding logout | Profile actions added since then push logout below the lazily built list | Both harnesses scroll the profile list to logout; the auth harness also asserts the privacy banner for the seeded legacy account |

Results on the local API 36 Pixel 10 Pro XL emulator with the exact
`scripts/test-real-backend-android.sh` runner against the disposable fixture
(`ecommerce-e2e`, rebuilt with `golang:1.26.11-alpine`):

- English native authentication: passed, including the profile privacy banner.
- Complete Thai shopping journey at font scale 2.0: passed — registration with
  policy consent and native keyboard, cart update, stock rejection with no
  order, retry to one paid order at the exact total, history, logout, login to
  the new account and final logout. No layout exception or missed hit test.
- Environment notes, not app defects: Gradle could not start inside this
  session until `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=…` moved Java's
  AF_UNIX pipe out of `%TEMP%` (`Unable to establish loopback connection`).
  After several runs the long-running emulator rendered a black FlutterView and
  every soft-keyboard request failed at `PHASE_CLIENT_VIEW_SERVED`; a cold boot
  without a snapshot fixed it, as in the earlier record.
- Settings ended at font scale 1.0 and IME setting 0; the task-started emulator
  and the fixture were stopped and removed. Other containers were untouched.

Still without native evidence: checkout with an address-book entry, emailed
codes (the fixture logs codes and the device cannot read them), account
deletion, the Privacy & data screen and export share sheet, and unpaid-order
pay-again/cancel. Remote CI has not run any of this.

### First remote CI run of this work — 2026-12-01

Pushing `d7b9756` ran all three workflows. Angular passed. govulncheck now
passes. Two failures remained and were fixed:

| Workflow | Cause | Fix |
| --- | --- | --- |
| backend `go test -race` | Parallel `marketplace_link_handler` tests each called `gin.SetMode`, racing on gin's global mode | The handler package sets the mode once in `TestMain`; `go test -race ./...` passed in a `golang:1.26.11` Linux container |
| frontend Android journey | On a clean checkout no APK exists, so flutter_tools reads the app id from the `namespace` literal in `app/build.gradle.kts`; it was a variable (`configuredApplicationId`), so the tool found no package (the same failure as the 2026-11-07 run). Local runs passed only because a prebuilt APK existed | `namespace` is now the literal `com.example.ecommerce_frontend` (MainActivity's package); `applicationId` still follows `ANDROID_APP_ID` |

The golangci-lint job still fails: `golangci-lint-action@v6` resolves a v1
binary built with Go 1.24, which cannot load a Go 1.26 module. It is marked
advisory (`continue-on-error`) and is left for the backend lint task.

The rerun at `8af891e` passed Angular and backend. The frontend Android job got
past the app id and failed in Gradle: the runner's default JDK 25 is newer than
Gradle 8.12 supports (`What went wrong: 25.0.5.1`). The workflow now installs
Temurin 21 with `actions/setup-java`, the JDK the local build uses.

**Result:** at `8f43aae` all three workflows passed. The frontend run
(`actions/runs/46484828916`) built on Temurin 21 and passed English auth and the
full Thai shopping journey at font scale 2.0 on the API 35 emulator, uploading
the `android-shopping-evidence` artifact. Backend and Angular last ran, and
passed, at `8af891e`; `8f43aae` changed only the frontend workflow and this
record. This is the first green remote run of the Android journey.

## Rerun after the uncommitted Flutter refactors — 2026-12-01

The working tree adds uploaded images, per-shop shipping on checkout, the order
timeline, ARB-only copy and the Flutter gate refactors (messenger provider,
leaf-value widgets, `ProductDetailBody`, storage datasources). The exact
`scripts/test-real-backend-android.sh` runner was run against the rebuilt
disposable fixture on a cold-booted API 36 Pixel 10 Pro XL emulator (no
snapshot, 4096 MB), with `JAVA_TOOL_OPTIONS` moving Java's socket directory:

- English native authentication: passed.
- Thai shopping journey at font scale 2.0: passed — registration with policy
  consent and native keyboard, cart update to quantity 2, stock rejection with
  no order and the cart kept, one paid order with the exact total and items,
  order history, new-account login and logout. No harness change was needed.
- Evidence (logs, `result.json`, four screenshots) was written to a local
  temporary directory, not committed. Settings ended at font scale 1.0 and IME
  setting 0; the fixture volumes and the task-started emulator were removed.

Still without native evidence at that point: image upload from the device, a
non-zero shop shipping fee, address-book checkout, emailed codes, account
deletion and unpaid-order pay-again/cancel. The shipping fee, address-book
checkout and pay-again/cancel gained native evidence on 2026-12-02 (below).

### Remote CI at `562dfb8` — 2026-12-01

The pushed refactors, client paging and shared limiter ran in all three
workflows, and all passed. The frontend run (`actions/runs/46593171420`) ran
296 tests and, on the API 35 emulator, English auth and the Thai shopping
journey at font scale 2.0, and uploaded the `android-shopping-evidence`
artifact.

## Address book, shipping fee, pay-again and cancel — 2026-12-02

The Thai shopping journey (`integration_test/real_backend_shopping_test.dart`)
now covers four flows that had no native evidence. Setup goes through the API;
every customer action goes through the app:

- **Shipping fee.** The seed seller gets a 40-baht shop fee for the run and its
  profile is restored afterwards. Checkout quotes ฿40.00, and the paid order
  carries `shipping_cost_satang` 4000 in a total of 262,000 satang.
- **Address book.** A default entry is created through the API. In checkout
  the customer adds a second address through the form (native keyboard) and
  chooses it in the sheet. The paid order's `shipping_address` snapshot
  names that entry, not the default. Registration's free-text address
  appears as a third entry marked `needs_review`.
- **Pay-again and cancel.** After signing in again, two buy-now orders are
  created through the API without confirming the mock payment. In the app, Pay
  again turns one paid and Cancel cancels the other; its reserved unit returns
  to stock.

The run found two app bugs, both fixed:

| Bug | Fix |
| --- | --- |
| Scrolling checkout down to the order button unbuilt the "Deliver to" card, the only watcher of the auto-dispose `checkoutAddressSelectionProvider`, so the order went to the default address. | `CheckoutScreen` listens to the selection, so it lasts while the screen does. `test/checkout_shipping_test.dart` reproduces this at 200% text. The test failed before the fix. |
| At 200% text the needs-review warning and its "Complete" button overflowed the narrow checkout card by 151 px. | The button sits on its own line under the warning. |

Harness fixes followed:

- `waitFor` described its finder before waiting. That printed the cached
  elements, which were gone once a route had been pushed.
- The third address in the sheet is scrolled into view at large text.
- Logout first waits for notifications to clear.

**Result.** The exact runner (`scripts/test-real-backend-android.sh`) ran
against the rebuilt disposable fixture on a cold-booted API 36 Pixel 10 Pro XL
emulator:

- English authentication passed.
- The Thai journey at font scale 2.0 passed, with every earlier step plus the
  four flows above. It took 6 runs: the first 5 failed on the issues above.
- Evidence was kept in a local temporary directory, not committed: logs,
  `result.json` and 10 screenshots, including `address-form-keyboard`,
  `checkout-address-shipping`, `unpaid-order` and `cancelled-order`.
- Settings ended at font scale 1.0 and IME setting 0. The fixture and the
  emulator were removed.

Still without native evidence: image upload from the device, emailed codes,
account deletion and a real Stripe payment sheet. Pay-again uses the mock
provider, whose sheet is a no-op.

### Remote CI failure at `3f49886` and a second address fix — 2026-12-02

The frontend run `actions/runs/46800258706` failed in the Thai journey. CI's
`pixel_7` profile is shorter than the local Pixel 10 Pro XL, so the address
sheet's "Add address" button started below its visible part and the tap
missed. The harness now scrolls it into view first.

To reproduce CI's screen, the local emulator ran with `wm size 1080x2400` and
`wm density 420` (reset afterwards). At that size the paid order went to the
default address again. A temporary trace showed the chosen id survived, but
`addressBookProvider`, also auto-dispose and watched only by the card, did
not. With the card scrolled away, checkout read no book and sent no
`address_id`, so the API used the default. The earlier fix had kept only the
choice alive, and its test checked only the choice.

`checkoutAddressProvider` now computes the delivery entry from the book and
the choice. `CheckoutScreen` watches it, which keeps both alive, and
`_placeOrder` reads it. The regression test now checks the `addressId`
checkout actually sends. Without the fix it sends `null`.

**Result:** at Pixel 7 geometry the full runner passed: English auth, and the
Thai journey at font scale 2.0 with the paid order on the chosen address.
The size, density and font scale were restored afterwards.

## Emailed codes over SMTP — 2026-12-02

The disposable fixture now has a capture mailbox: `axllent/mailpit:v1.34.1`
(SMTP 1025 inside Compose, HTTP API on host 18025). The fixture backend sends
through the real SMTP adapter (`EMAIL_PROVIDER=smtp`, `SMTP_HOST=mailpit-e2e`).
The runner passes `E2E_MAILBOX_URL=http://10.0.2.2:18025`, and the journey reads
each code from Mailpit's API. The contract test checks that define.

The Thai journey now verifies the new account's email from the profile with
the mailed code (`email_verified` true through the API). Before the second
sign-in it resets the password through "forgot password" with the mailed
code: the old password gets 401 and sign-in uses the new one.

The run found an app bug, now fixed. `RouterRefresh` refreshed the router on
every auth state change. When verification updated the signed-in user, the
refresh rebuilt the pushed verify page, its state was dropped mid-action, and
the screen stayed open instead of returning to the profile. The router now
refreshes only when what the redirect reads changes: bootstrapped, signed in,
admin. `test/router_refresh_test.dart` failed before the fix (two refreshes
from user updates) and passes after it.

**Result:** at Pixel 7 geometry the full runner passed, every earlier step
plus both email flows. This proves delivery through the SMTP adapter to a real
SMTP server. A real provider (TLS, authentication, deliverability) is still
unverified.

## Profile photo upload and account deletion — 2026-12-02

**Photo.** On the profile the journey taps Edit, then the camera button (now
with a localized tooltip and a key). The app reads a 96x96 PNG the test wrote
to the device and uploads it to `POST /users/me/profile-image`. The backend
re-encodes it, stores it and serves it back as an image, and the avatar shows
it. Photo access is real: the runner grants `READ_MEDIA_IMAGES` from a
background retry once `flutter drive` has installed the app, and the test
checks the grant. Only the Android photo picker is replaced, because it is
native UI a Flutter test cannot tap.

**Deletion.** Deleting the journey account is refused while its paid orders
are open ("finish or cancel open orders"), and the account still answers.
Then a fresh account with no orders signs in through the app and deletes
itself. The app returns to login with "account deleted", and the old token
and password both get 401.

The run found an app bug, now fixed. The login screen showed an auth message
only when the message changed while it was open. Signing out sets the message
before the router opens a new login screen, so "account deleted" (or an
expired session) never appeared. `test/login_message_test.dart` failed before
the fix and passes after it.

**Result:** at Pixel 7 geometry the full runner passed every step. Flutter has
304 tests.

## Load more against the real API — 2026-12-02

Until now Load more had only run against test doubles. After cancel, the
journey creates 20 more unpaid orders through the API (paced well under the
per-IP limit). Pull to refresh then shows the 20 newest, and the journey's
first paid order is not built at all. Load more fetches page 2 of the 23
orders, the button goes, and scrolling reaches the first orders.

**Result:** at Pixel 7 geometry the full runner passed every step.

### Remote CI crash after these journeys and Skia on CI — 2026-12-02

From `74ce061` the CI journey stopped mid-run: the app's VM service
disappeared, adb reported the device offline, and the emulator action could
not even connect to kill it. The step first sat until the job limit, until
`08b4465` bounded the cleanup's adb calls (more emulator memory, also in
that commit, did not help). The last device log was always about one second
after reopening the profile screen.

The CI runner has no GPU, so the emulator renders on the host with
SwiftShader. Locally, the API 36 emulator cold-booted with
`-gpu swiftshader_indirect` reproduced it. Windows recorded
`qemu-system-x86_64.exe` access violations (0xc0000005) in JIT-compiled
code, so the emulator process itself crashed, not the app.

| Local emulator, Pixel 7 geometry | Renderer | Result |
| --- | --- | --- |
| SwiftShader | Impeller (Vulkan) | emulator crashed during auth |
| SwiftShader, `-feature -Vulkan` | Impeller | crashed opening the profile |
| lavapipe (Vulkan) | Impeller | crashed opening the profile |
| SwiftShader | Impeller, gradient text without `ShaderMask` | got past the profile, crashed after the paid order |
| SwiftShader | Skia (`--no-enable-impeller`) | full journey passed |

No single widget is to blame, so the fix is at the renderer level, and only
for CI. With `E2E_NO_IMPELLER=true`, which the workflow sets, the runner passes
`--no-enable-impeller` to both device runs. Local runs on a
hardware-accelerated emulator keep Impeller, the production renderer. The
runner contract test gained a `no-impeller` scenario and checks that the flag
is otherwise absent.

**Result:** on the local SwiftShader emulator, Skia kept the emulator alive in
all three runs. A runner copy that skipped auth passed the full journey. The
committed runner with `E2E_NO_IMPELLER=true` passed auth twice, but both of its
journeys stopped at the address-form keyboard check: Android reported the
keyboard shown, but Flutter's bottom inset stayed 0. The second of those runs
tried a retry that closes and reopens the keyboard, but the inset still
never arrived, so the retry was dropped. That check passed on every CI run
that reached it, so it is recorded as a flake on the slower local software
renderer, to watch on CI.
CI rendering now differs from production; Impeller on devices is covered
by the local hardware-accelerated runs.

## UI detail batch — 2026-12-02

A throwaway screenshot tour (seeded customer and seller, generated product
photos) captured 37 customer and seller screens at Pixel 7 geometry. From
its audit these were fixed:

- Counts use ICU plurals in EN/TH (`itemCount`, `unitsSoldCount`,
  `orderCount`, `savedCount`, `viewCount`); "1 items" and "1 units sold" are
  gone. The seller analytics tab and the order discount rows were still
  English-only and are now in the ARB files.
- The seller dashboard's add-product button shows only on the Products tab;
  it covered the last row of every other tab.
- Checkout and order lines share `AppLineItemTile` (price and `× quantity` on
  one row), and both totals use `AppTotalRow`, which wraps the amount under
  the label at large text.
- A sold-out product shows an "Out of stock" badge on its photo, an
  explanation instead of the quantity picker, and no zero saved/view chips.
- `AppOrderStatusBadge` styles order status the same in the customer, seller
  and admin lists: awaiting payment on the brand gradient, open orders on the
  accent gradient, closed ones as an outline. Seller orders show their number.
  A ledger movement of 0 is no longer red.
- Skeleton placeholders (`AppSkeletonList`, `AppSkeletonProductGrid`,
  `AppSkeletonDetail`, one "Loading" semantics node, still with reduced
  motion) replace spinners on home, product, cart, orders, order detail,
  wishlist, notifications and the seller tabs.
- The product photo flies from the catalog, storefront and wishlist grids into
  the product page (one Hero per product per screen; rails that repeat a
  product leave it off). Product pages gained a cart button. Cart and bell
  counts pop in through `AppCountBadge`, which hides at 0. Adding to the cart
  gives a light haptic.

**Result:** `dart analyze` clean, the gate reports 0 findings on the changed
files, 322 Flutter tests (7 new in `test/ui_detail_test.dart`), the
deterministic journey, and the native runner (English auth, Thai shopping
at font scale 2.0) passed on the local API 36 emulator. Hero flights, haptics
and skeleton motion were not checked by eye on a device.

### Remote CI failure at `f7d9cab` — 2026-12-06

`f7d9cab` gave the seeded demo users the consents registration records. The
English auth harness still waited for the profile privacy banner, which it
had asserted for the seeded legacy account since 2026-12-01, and timed out on
CI. It now waits for the profile's edit button and asserts the banner is
absent. Seeded fixture users no longer exercise the banner natively; the
widget test in `test/privacy_settings_screen_test.dart` still covers it.

## Flash sales, back-in-stock alerts, product Q&A and receipts — 2026-12-07

The four customer features shipped after 2026-12-02 joined the Thai journey
(`integration_test/real_backend_shopping_test.dart`), run by
`scripts/test-real-backend-android.sh` on a cold-booted local API 36
emulator (`Pixel_10_Pro_XL`) against the disposable fixture. The fixture now
sets `RESTOCK_ALERT_SWEEP_SECONDS=2` so a restock notifies within seconds.

- **Flash sale.** The journey creates a speaker with a running 25% sale (5
  units, 2 per customer) through the seller API. The home rail shows it, the
  product page shows the banner, "-25%" and ฿967.50, and the cart line shows
  the sale price, the struck-through ฿1,290.00 and the "แฟลชเซล" tag; the
  API cart line carries the sale id and both prices. The line is then removed
  so the existing checkout assertions hold. Screenshot `flash-sale-cart`.
- **Back in stock.** On a sold-out lamp the customer taps "notify me"; the
  seller restocks it through the API; the worker writes the notification,
  which the customer opens from the bell to land on the lamp, now in stock.
  Screenshot `back-in-stock`.
- **Product Q&A.** On the headphones the customer asks a Thai question with
  the native keyboard; it shows on the page and the public API returns it.
  Screenshot `product-question`.
- **Receipt.** On the paid order the customer downloads the receipt over the
  device's network stack (a 145 KB PDF named `receipt-<order>.pdf`, with the
  embedded fonts). The Android share sheet is native UI the test cannot tap,
  so the app runs with a recording `FileShareGateway`, the same approach as
  the photo picker.

**Bug found and fixed.** The notifications list is kept for the session (the
home bell counts from it), so a notification written after it loaded — the
back-in-stock alert here — did not show until the customer pulled to
refresh. `NotificationsScreen` now reloads the list when it opens, keeping
the cached items on screen while it loads
(`test/notifications_screen_test.dart`). The home bell also gained the key
`homeNotificationsButton`.

**Result:** the English auth test and the Thai shopping journey at font
scale 2.0 passed end to end (exit 0), with every earlier checkpoint
unchanged; `dart analyze` clean and 358 Flutter tests passed. Not verified
natively: the share sheet itself, and buying at the sale price (covered by
the Go integration test `TestFlashSaleFromScheduleToSoldOut`). The bell
count still refreshes only when its list reloads.

## 2026-12-10: five-tab navigation and shop chat

Run with `frontend/scripts/test-real-backend-android.sh` from Git Bash on a
cold-booted local API 36 Pixel 10 Pro XL emulator against the disposable
fixture (`testdata/docker-compose.e2e.yml`, rebuilt with the day's backend).

- **Shop chat (new step).** After the product question the customer taps
  "แชทกับร้านค้า" in the seller card, writes the first message in the text
  dialog, lands in the chat, and sends a second message from the composer
  with the native keyboard. The API lists one conversation whose two
  messages match, the first carrying the product id. Screenshot `shop-chat`.
- The journey now reaches every tab through the five-tab bottom navigation.

**Found and fixed.**

- The English auth test waited for the profile's edit button straight after
  opening the Account tab. The account hub now lists Chats (and Shop chats
  for sellers) above it, so at 200% text the lazy list had not built it.
  The test now scrolls to it, as it already did for logout.
- An "Added to cart" message stayed on screen when the customer switched to
  the Cart tab and covered the checkout button. `MainNavigationShell` now
  clears messages when a tab is selected
  (`test/main_navigation_shell_test.dart`).
- The PowerShell recipe above lacked `E2E_MAILBOX_URL` and the photo
  permission grant; it now passes the mailbox, and the section notes that
  the script is the canonical runner.

**Result:** English auth and the Thai journey at font scale 2.0 passed end to
end (exit 0), every earlier checkpoint unchanged; `dart analyze` clean and
396 Flutter tests plus the deterministic journey passed. Font scale and the
IME setting were restored (1.0) and the fixture volumes removed. Not verified
natively: the shop's side of the chat (covered by the Go integration test
`TestCustomerAndShopChat`) and receiving a chat push on a device.

## 2026-12-10: Flutter 3.50.2, AGP 9 and built-in Kotlin

The same runner, unchanged, against the toolchain upgrade: Flutter 3.50.2 /
Dart 3.14.2, AGP 9.3.1, Gradle 9.5.0, AGP built-in Kotlin
(`android.builtInKotlin=true`, the Kotlin Gradle plugin removed), compileSdk 37
and every package on its latest major (Firebase 5/13/17/0.12/6, Stripe 16,
go_router 18, secure storage 11, permission_handler 13, share_plus 13,
cached_network_image 4). `MainActivity` is compiled by AGP's
`built_in_kotlinc`; every plugin builds without the Kotlin Gradle plugin.

**Emulator rendering.** Started from the desktop app with default options,
the emulator chose software rendering (SwiftShader GL, llvmpipe Vulkan), and
the emulator process crashed (exit 139) seven seconds into the auth test,
twice. This is the case the runner's `E2E_NO_IMPELLER` comment describes.
Started with `-gpu host` (the RTX 5060 Ti), the default Impeller renderer ran
the whole journey.

**Result:** English auth and the Thai journey at font scale 2.0 passed end to
end (exit 0) on a cold-booted API 36 Pixel 10 Pro XL, with every checkpoint
unchanged, including chat, profile photo, receipt download and account
deletion. Font scale was restored to 1.0 and the fixture volumes removed.
A signed release APK built with a throwaway key (deleted afterwards) passed
`apksigner verify` (v2 scheme); its `libapp.so` has no debug sections. CI's
Skia emulator run on Flutter 3.50.2 is not yet verified.

## 2026-12-10: unread chat badges and the shop's side of chat

The Account tab and its Chats and Shop chats rows show unread chat messages
(`GET /conversations/unread`, `/seller/conversations/unread`), refreshed when
the Account tab opens and after a chat is read. The Thai journey (font scale
2.0, `-gpu host`) now signs the fixture seller in at the existing sign-out:
the Account tab shows the customer's two messages as unread, Shop chats opens
the conversation, the shop answers with the native keyboard, and the API
reports the shop's unread count as 0. After the customer signs in again, the
Account tab and the Chats row show one unread message, the reply opens, and
both badges clear.

**Found and fixed.**

- The conversation row's date and unread badge sat in a `ListTile` trailing
  column, capped at 56 px, and overflowed by 14 px at 200% text on the
  shop's list. The date now sits beside the name and the badge beside the
  preview (`chat_test.dart` covers Thai at 200% text; it fails on the old
  layout).
- The harness's "question shown" and "message sent" waits could pass while
  the request was still in flight: `find.text` also matches the text still
  in the input. `ShoppingTest.waitForSent` now waits until the text has left
  the input (the dialog closed or the composer cleared, which happen only
  after the server accepted it).

**Result:** English auth and the Thai journey passed end to end (exit 0);
`dart analyze` clean and 401 Flutter tests plus the journey passed.

## 2026-12-10: report and block in chat

After reading the shop's reply, the Thai journey (font scale 2.0) long-presses
it, picks "spam" in the report dialog and sees the confirmation; blocks the
chat from the menu (confirmed in a dialog), sees the banner replace the
composer while the API refuses the shop's message (403 `chat_blocked`); then
unblocks and gets the composer back. Screenshot `chat-blocked`.

**Found and fixed in widget tests first:** a "Chat blocked" message would have
covered the banner's Unblock button, so blocking shows no message; the
banner is the feedback.

**Result:** English auth and the Thai journey passed end to end (exit 0) on
the `-gpu host` emulator against a fixture rebuilt with the new API.

## 2026-12-10: screen-reader audit

Every journey screenshot (19 screens, Thai at font scale 2.0) now also runs
Flutter's `labeledTapTargetGuideline` and `androidTapTargetGuideline` on the
device's semantics tree, the tree Android hands to TalkBack. Findings are
collected and the journey fails at its end if there are any, so one run lists
them all. TalkBack itself was not driven: these checks cover labels and
target sizes, not reading order or announcements.

**Found and fixed.**

- The report flag on questions and reviews was 40 dp (compact density); it
  is now 48 dp (`content_report_test.dart` checks it).
- Widget-level, in the new `screen_reader_test.dart` (catalog, product,
  cart, wishlist, notifications, chats, chat; English and Thai): the cart's
  shop, line and select-all checkboxes had no label ("Select {name} for
  checkout" now), and the home subtitle measured 4.37-4.46:1 contrast on the
  hero panel, under 4.5:1.
- The harness scrolled to a button while the keyboard was still closing; the
  list re-laid out and dropped the password-reset button before the tap.
  `ShoppingTest.dismissKeyboard` now waits for the keyboard inset to reach 0
  (11 call sites).

**Result:** English auth and the Thai journey passed (exit 0) with no
screen-reader findings; 422 Flutter tests plus the journey passed.

## 2026-12-11: live chat

An open chat now follows the conversation's Server-Sent Events stream
instead of polling every 5 seconds. With the customer's chat open, the
journey posts the shop's reply through the API and requires it on screen
within 4 seconds: it appeared after 280 ms. The first attempt on the
emulator left running since the previous day hung at app start (exit 124,
no app output); a cold-booted emulator passed English auth and the Thai
journey (exit 0) with no screen-reader findings.

## 2026-12-11: search ranking, returns and the staged lints

The journey was rerun unchanged after relevance search, after returns and
exchanges, and after the first `flutter_skill_lints` round (which touched
the checkout address sheet, profile save and seller screens). Each run
passed English auth and the Thai journey at 200% text on a cold-booted
API 36 emulator (`-gpu host`) against a rebuilt fixture, with the live shop
reply on screen after 268-281 ms and no screen-reader findings. Returns
have no native step: the customer and shop screens are covered by widget
tests and by the screen-reader test in English and Thai, and the API flow
by the MongoDB integration suite.

### Remote CI at `70a4647` — 2026-12-11

The first remote run after the Flutter 3.50.2 / AGP 9.3.1 / built-in
Kotlin upgrade and the `flutter_skill_lints` adoption passed the frontend
workflow: analyze, the format check, the tests and the API 35 Android
journey on the GPU-less runner (Skia). The dashboard workflow passed; the
backend workflow passed its tests and lint but failed govulncheck on
go1.26.11, fixed by moving to go1.26.12.

## 2026-12-16 — floating tab bar

After the floating gradient tab bar and its follow-ups (`92bc8c8` to
`3d95bf2`), `scripts/test-real-backend-android.sh` ran on the local
Pixel 10 Pro XL emulator (API 36, `-gpu host`) against the disposable
fixture, twice:

- **Gesture navigation:** English auth passed; the Thai shopping journey at
  font scale 2.0 passed every step through account deletion and the
  screen-reader audit.
- **Three-button navigation** (`navbar.threebutton` overlay): both passed
  again. Tab taps go through `ShoppingTest.tapTab`, which brings the bar
  back when it has slid away on scroll.

The emulator was put back to gesture navigation and font scale 1.0, then
stopped; the fixture was removed. From the Claude desktop app the emulator
hangs at boot when started from the agent's own shell; started from a
Terminal-panel tab it boots normally.

Seen at 200% Thai: each tab shrinks its icon and label on its own to fit
its circle, so the five tabs come out at different sizes (Home smallest).
Nothing overflows or fails; it is a look to even out.

After `e5dbe69` (one shared text scale for all tabs) the same runner passed
again in gesture navigation; at 200% Thai the five tabs now show same-size
icons and labels.

## 2026-12-26 — filters, chat photos, no connection, categories and staff

`integration_test/support/shop_team_journey.dart` is a third journey in the
shopping target. In Thai at font scale 2.0, against the real API, it covers:

- the owner invites a person to look after the products; the person accepts,
  sees only the product tabs, hides a product (the public API answers 404) and
  shows it again; the owner reads both in the activity log and removes the
  person, whom the API then refuses (403);
- the notice about a sign-in on a new device, in the app and in the mailbox;
- a category an admin added, by its Thai name, in the catalog and on the card;
- reviews by stars and with photos; my orders by product name and status;
- a photo sent in a chat and opened again;
- airplane mode: a kept order and product open under the "no connection" note,
  buying is off, and it comes back with the connection.

Only the host can switch airplane mode. The journey logs
`E2E: connection off, please` (or `on`), the runner follows the log and
switches it, and the journey goes on once its own request fails or works. The
runner always switches it off at the end. Running the target without the script
therefore stops at that step.

The first runs found and fixed: a chat that was left kept its live-updates
request open for up to five minutes (five per account are allowed, so a sixth
chat got no live updates); product cards showed a category's code instead of
its name, and a long name would have run under the sale badge; the "no
connection" note filled over a third of the screen at 200% text; and "Buy
again" stayed on without a connection.

## 2026-12-26 — vouchers, note, planned products, Thai search, new address

`integration_test/support/shop_offers_journey.dart` is one more journey in the
shopping target. In Thai at font scale 2.0, against the real API, it covers:

- the shop hides a product, plans when it goes on sale with the system's date
  and time dialogs, then shows it right away (the public API answers 404, then
  200);
- a Thai search with a missing tone mark finds the product under the
  "showing results for" note;
- choosing a variant shows that variant's own photo;
- a voucher saved on the shop page is in the wallet, checkout suggests it, and
  the paid order carries the discount and the note to the shop;
- after the delivery, the reminder to review is in the notifications (the
  fixture sends it at once: `REVIEW_REMINDER_DELAY_MINUTES` is 0);
- the account moves to another email address with the code mailed there.

The planned time itself is not waited for: the worker that shows the product
is covered by the MongoDB integration tests. The test calls the search field's
submit action, because it cannot press the native keyboard's search key.

The first run's screenshots showed the end of a voucher's code cut off on the
shop page at 200% text; that is fixed. The complete runner then passed on
API 36: English sign-in, and all five shopping journeys in Thai.

## 2027-01-01 — comparing, address change, photos, discount, shipping, news

`integration_test/support/shop_reach_journey.dart` is one more journey in the
shopping target. In Thai at font scale 2.0, against the real API, it covers:

- two products compared side by side, the second found by searching;
- a paid order sent to another address of the customer's address book;
- a photo added to a return and one sent with a support request;
- a quantity discount set by the shop, and three units bought at that price;
- a parcel number typed in the list of waiting orders, checked and shipped;
- shop news, sent by the shop and opened from the follower's notifications.

It passed on its own on API 36.

The complete runner then passed on a new, empty fixture (API 36): English auth,
and all five Thai journeys at font scale 2.0 with no screen-reader findings.
The first attempt failed on the harness: the scroll helper did not know the
shop's new order list (a `CustomScrollView`), and one screenshot was taken with
a row cut off below the title bar. Not covered natively: the shop's order search,
the stock forecast, delivery dates and cart reminders.

## 2027-01-01 — forecast, shop order search, delivery days, cart reminder

`integration_test/support/shop_ahead_journey.dart` is one more journey in the
shopping target. In Thai at font scale 2.0, against the real API, it covers:

- the shop's stock forecast lists a product that sold;
- the shop finds one of its orders by the product's name;
- the shop enters its packing and delivery days in the storefront profile;
- the reminder of a cart that was left opens the cart (the fixture sends it
  after a minute: `CART_REMINDER_DELAY_MINUTES` is 1);
- checkout shows the delivery days, and the order keeps the same ones.

It passed on its own on API 36 with no screen-reader findings. The first attempt
failed on the test: it looked for a product name on the shop's order cards,
which show the order number only.

## 2027-01-01 — sizes, bundle, automatic answer, shop section, cancel reason, points

`integration_test/support/shop_terms_journey.dart` is one more journey in the
shopping target. In Thai at font scale 2.0, against the real API, it covers:

- a product page with specifications and a size table;
- a bundle put into the cart with one button, and its 10% off at checkout and on
  the order;
- a message to a shop outside its hours, and the automatic answer, marked as such;
- the shop's own section on its page;
- an unpaid order cancelled with a reason, which the order keeps;
- the loyalty points page with its rules, for a customer without points.

Not covered natively: spending points (they are only given 14 days after a
delivery; the MongoDB suite moves the dates and covers earning, spending, refunds
and release), review filters, copying a product and setting the shop's days off.

The first attempts failed on the test. Related products that are kept alive but not
laid out yet make a finder that skips offstage widgets throw, so the journey looks
for the bundle with `skipOffstage: false`.

The first complete run failed in three of the seven shopping journeys, all on the
harness. The new buttons on the seller's product card moved "show" under a message
that stays for a few seconds, so the tap hit the message; the journey now waits for
it to go. The last two journeys got 429 at sign-in, because every journey uses the
same seller account; the fixture now allows more sign-ins per account.

The complete runner then passed on a new, empty fixture (API 36): English auth, and
all seven Thai journeys at font scale 2.0 with no screen-reader findings.

## 2027-01-01 — product copy, day off, review filter, paying with points

`integration_test/support/shop_rewards_journey.dart` is one more journey in the
shopping target. In Thai at font scale 2.0, against the real API, it covers:

- the shop copies a product; the copy opens for changes, hidden and without stock;
- the shop sets Sunday as a day off in the storefront profile;
- the customer shows only the five-star reviews of a product;
- 20 points, earned with a delivered order, take 20 baht off the next checkout (the
  fixture gives points right after delivery: `POINTS_DELAY_MINUTES` is 0).

It passed on its own on API 36 with no screen-reader findings.
