# Task log

One entry per finished task, newest last, committed with the task itself.
Each entry says what changed, why, how it was verified, and what was not
verified.

## 2026-12-16 — Floating tab bar follow-ups

The phone shell's bottom navigation became a floating gradient bar with a
circular selected tab in `92bc8c8`. These ten follow-ups come from building
and testing it.

### 1. Tab label contrast

- **Problem:** unselected tab labels and icons were white at 88% opacity.
  Blended over the gradient's lightest red (`#D23C2B`) that measured
  4.0:1, under the 4.5:1 WCAG minimum for text. Dark mode passed.
- **Change:** `MainNavigationTab` draws unselected tabs in full `onBrand`,
  which the theme test already guarantees at 4.5:1 on every gradient stop.
  The selected tab is still told apart by its circle, colour and bold label.
- **Test:** `main_navigation_shell_test.dart` reads the colours the tabs
  actually draw, blends them over each gradient stop and checks 4.5:1 in
  the light and dark themes: unselected label and icon, the selected label
  on its circle, and the badge number on its badge. It failed at 4.0:1
  before the change.
- **Verified:** `dart analyze` clean, 512 Flutter tests and the
  deterministic journey pass.
- **Not verified:** screenshots were not rebuilt (labels only get brighter).

### 2. Dark-mode check

- **Change:** the screenshot catalogue gained a "Flutter app — dark mode"
  section (`f57*`): Home, Wishlist, Cart, Notifications and Account in the
  dark theme, one per tab of the floating bar. A screen's `theme: 'dark'`
  sets the app's stored theme (`flutter.app_theme_mode`) the way `lang`
  already sets the language.
- **Also:** `npm run screens -- --only=f57,f10-` captures only the screens
  whose ids start with those prefixes, plus the screens they continue from,
  and leaves `manifest.json` and `catalogue.pdf` as they were. A check now
  takes about a minute plus the Flutter build instead of all 101 screens.
- **Result:** the dark bar is the pink gradient with dark maroon labels and
  icons; the selected circle is the dark surface with pink icon and label;
  badges are maroon on the bar and pink on the circle. All readable; the
  4.5:1 widget test from task 1 already covers the dark theme.
- **Verified:** `npm run test:tools` (6 pass, including `--only` selection
  and dark coverage of all five tabs); `npm run screens -- --only=f57,f10-,f26`
  captured 8 of 8.
- **Not verified:** the full 101-screen catalogue PDF was not rebuilt with
  the new section; the next full `npm run screens` adds it.

### 3. Badge semantics

- **Problem:** a screen reader read each tab as its label and then a bare
  badge number ("Cart", "1"), with no hint of what the number counts or
  where the tab sits.
- **Change:** each tab is one screen-reader node, a selected-state button
  with a tap action, labelled with its name, what the badge counts and its
  position: "Cart, 1 item, Tab 3 of 5", "Alerts, 3 unread notifications,
  Tab 4 of 5", "Account, Tab 5 of 5" with no unread chats. Counts reuse
  `itemCount` and `chatUnreadCount`; one new key, `navUnreadNotifications`
  (EN/TH). The position comes from Material's localized `tabLabel`.
- **Test:** the shell test checks the English labels, button, selected and
  tap semantics, that a semantics tap opens the tab, and that the Thai
  labels use the Thai strings.
- **Verified:** `dart analyze` clean, 514 Flutter tests and the
  deterministic journey pass. Only the new key's lines of the l10n files
  were committed; other uncommitted ARB edits stay in the working tree.
- **Not verified:** TalkBack on a device.

### 4. Content hidden behind the floating bar

- **Problem:** the shell reports the floating bar as bottom padding in
  `MediaQuery`, but a `ListView`/`GridView` only adds that padding when it
  has none of its own, and a `CustomScrollView` never does. Scrolled to the
  end, the last item of Home (pagination), Wishlist (both tabs),
  Notifications and Account sat under the bar. Cart was already fine: its
  checkout footer lifts the list.
- **Change:** `core/extensions/scroll_insets.dart` adds
  `context.bottomInset` and `context.clearBottomInset(padding)`. Wishlist's
  grid, Following list, the three Notifications lists and the Account list
  add the inset to their padding; Home ends with a spacer sliver of that
  height.
- **Test:** `tab_bar_overlay_test.dart` puts each tab's real screen in the
  shell at 390x844 and 320x640, scrolls its list to the very end (repeating
  while lazy lists grow) and requires the last visible text to end above the
  bar. It failed for Home, Wishlist, Notifications and Account before the
  change; all 10 cases pass after.
- **Verified:** `dart analyze` clean, 524 Flutter tests and the
  deterministic journey pass.
- **Mistake and repair:** a `dart format lib` run reformatted 33 generated
  `.g.dart` files (AGENTS.md says not to). They were regenerated with
  build_runner and the nine whose sources match HEAD were restored from
  HEAD; the generated files now match the starting working tree.
- **Not verified:** screens pushed on top of the shell are unaffected (they
  cover the bar); native Android insets are task 9.

### 5. Tap the open tab to go back to the top

- **Before:** tapping the open tab called `goBranch(initialLocation: true)`,
  which returns the branch to its first page. Every branch has only one
  page, so nothing visible happened.
- **Change:** the shell records the tap in `tabReselectProvider` (a
  numbered `TabReselection`). Each tab route wraps its page in
  `ScrollToTopOnReselect`, which animates the route's
  `PrimaryScrollController` positions back to the top. The real tab pages'
  main lists attach to that controller on phones without a controller of
  their own (both Wishlist tabs attach; each returns to the top). The
  branch reset is kept for when a branch gains pages; Notifications also
  still reloads.
- **Test:** the shell test scrolls a list, taps another tab (no scroll),
  then the open tab (back to 0). The overlay test does the same on each
  real tab screen after scrolling it to the end. Removing the shell's
  reselect call fails both.
- **Verified:** `dart analyze` clean, 525 Flutter tests and the
  deterministic journey pass. Only the new provider's `.g.dart` was
  generated (`--build-filter`).
- **Not verified:** on the web build `PrimaryScrollController` is not
  inherited on desktop browsers, so the screenshot app will not scroll
  back; Android and iOS do.

### 6. Sliding circle and haptics

- **Change:** the selected circle is one shape drawn by the bar
  (`AnimatedPositioned`, key `AppWidgetKeys.navSelectedIndicator`) that
  slides to the tapped tab in 320 ms; the tab's icon and label colour
  animate with it (`TweenAnimationBuilder`). Changing tabs gives a
  `HapticFeedback.selectionClick`; tapping the open tab does not (it
  scrolls to the top instead). With the system's reduced-motion setting the
  circle and colours change at once. A device that rejects haptics is
  ignored.
- **Test:** the circle is a centred circle on the open tab holding its icon
  and label; halfway through the slide it sits between the old and new tab
  and ends on the new one with the colours swapped; reduced motion moves it
  in one frame; the platform channel gets exactly one selection tick per
  tab change.
- **Verified:** `dart analyze` clean, 528 Flutter tests and the
  deterministic journey pass. Only the new key's line of
  `app_widget_keys.dart` was committed.
- **Not verified:** how the tick feels on a device (task 9).

### 7. Hide the bar while scrolling down

- **Change:** `MainHideOnScrollScaffold` listens to the page's vertical
  `UserScrollNotification`s: scrolling down slides the floating bar away
  (`AnimatedSlide`), scrolling up or reaching the top brings it back, and so
  does opening another tab (for example from a push notification). A
  sideways product rail is ignored. The page keeps the bar's space as bottom
  padding, so nothing jumps. The bar never hides for screen-reader users
  (`accessibleNavigation`), and with reduced motion it moves at once.
- **Harness:** the real-backend shopping journey taps tabs after scrolling
  pages, so its 14 tab taps go through `ShoppingTest.tapTab`, which drags
  the page down a little when the bar is off screen, then taps. The auth
  and deterministic journeys tap tabs before scrolling.
- **Test:** shell tests: down hides it with the padding kept, up shows it,
  a sideways rail leaves it, accessible navigation keeps it, and a tab
  change brings it back.
- **Found while testing:** the "scrolling down" notification arrives as the
  drag starts, before the list moves, so it cannot require "not at the
  top"; only the settled (idle) state checks the top.
- **Verified:** `dart analyze` clean, 532 Flutter tests and the
  deterministic journey pass.
- **Not verified:** `ShoppingTest.tapTab` runs only in the native Android
  journey (task 9).

### 8. Golden tests

- **Change:** `test/tab_bar_golden_test.dart` keeps reference images of the
  bar in `test/goldens/`: light theme with Cart open and two badges, dark
  theme, and Thai at 200% text on a 320x640 phone. Text and icons draw as
  blocks in Flutter's test font, the same on every machine, so the images
  pin layout, colours, gradient, shadow, circle and badges.
- **Tolerance:** a comparator local to that file accepts up to 0.5% of
  differing pixels, for rasterising differences between Windows (where the
  images were made) and the Linux CI runner. Moving the bar's inset by
  2 px differs by 4.8% and fails all three, so real changes still fail.
- **Also:** the bar sits in its own `RepaintBoundary`, so the page
  scrolling behind it does not repaint it, and the golden captures the bar
  alone. `/test/failures/` (diff images of a failing golden) is ignored.
- **Verified:** `dart analyze` clean, 535 Flutter tests and the
  deterministic journey pass; the three images were inspected.
- **Not verified:** the goldens on the Linux CI runner (not pushed); if
  they fail there beyond 0.5%, regenerate them on Linux.

### 9. Native Android run — blocked

- **Attempted:** started the disposable `ecommerce-e2e` fixture (healthy)
  and the `Pixel_10_Pro_XL` AVD (API 36) with `-gpu host`, once normally
  and once cold (`-no-snapshot-load`). Both times QEMU's main loop and CPU
  threads stopped responding during boot ("detected a hanging thread"),
  the emulator showed its crash dialog and `adb devices` never listed it.
  The emulator processes this run started were stopped and the fixture was
  removed.
- **Not run:** `scripts/test-real-backend-android.sh` (English auth, Thai
  shopping at font scale 2.0), the gesture versus three-button navigation
  comparison, and the first real use of `ShoppingTest.tapTab` from task 7.
  The verification record is unchanged.
- **Next:** start the emulator outside this app (Android Studio's Device
  Manager), then run the script from `frontend/` under Git Bash with
  `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=<path outside AppData>`
  and `E2E_ARTIFACT_DIR` set.

### 10. Docs

- **Change:** `docs/feature-map.md` describes the floating bar (look,
  sliding circle, haptic, hide on scroll and its exceptions, screen-reader
  labels, reselect to top) and the rule for tab pages: a list with its own
  `padding` adds `context.clearBottomInset(...)`, a sliver page ends with a
  `context.bottomInset` spacer. `AGENTS.md` adds `npm run screens --
  --only=...`, the dark `f57*` section, `ShoppingTest.tapTab` and the
  pending native run; `docs/project-overview.md` notes the new bar.
- **Verified:** the full `npm run screens` catalogue rebuilt 106 of 106
  (101 plus the five dark screens) with no failed step; the end of Home now
  shows its pagination above the bar.
- **Not changed:** `README.md` has other uncommitted edits in the working
  tree and was left alone.

### 9. Native Android run — done (update)

- **Unblocked:** the emulator boots when started from a Terminal-panel tab
  rather than the agent's own shell.
- **Result:** `scripts/test-real-backend-android.sh` passed in gesture
  navigation and again with the three-button bar: English auth and the
  Thai shopping journey at font scale 2.0, including the first native use
  of `ShoppingTest.tapTab`. Recorded in
  `docs/android-shopping-verification.md`.
- **Finding:** at 200% Thai the tabs shrink independently, so icon and
  label sizes differ between tabs. A possible follow-up: one shared scale
  for all five tabs.
- **Restored:** gesture navigation, font scale 1.0; emulator stopped and
  fixture removed.

### 11. Even tab sizes at large text

- **Problem (found on the native run):** at 200% Thai each tab's
  `FittedBox` shrank its own icon and label to fit its circle, so the five
  tabs came out at different sizes (Home smallest).
- **Change:** `MainFloatingNavigationBar.sharedTextScale` measures every
  label (bold, as when selected) under its icon and finds the largest text
  scale at which all of them fit a tab circle's content square, refining
  the estimate because text does not grow exactly in proportion to scale.
  The bar caps all tabs at it (`MediaQuery.withClampedTextScaling`), so
  icons keep 24 px and every label has the same size; the per-tab
  `FittedBox` stays only as a rounding guard. At normal text sizes the
  real labels already fit, so nothing changes there.
- **Test:** at 200% Thai on a 320x640 phone all five icons draw at 24 px
  and all labels at the same height. Without the cap the icons drew at
  about 8 px and the test failed. The three goldens were regenerated: the
  test font draws every character as a full square, so in tests all tabs
  now shrink together.
- **Verified:** `dart analyze` clean, 536 Flutter tests and the
  deterministic journey pass; the new images were inspected.
- **Not verified:** a native Android run after this change.
- **Native re-run (same day):** after `e5dbe69`,
  `scripts/test-real-backend-android.sh` passed again on the API 36
  emulator in gesture navigation (English auth, Thai shopping at font
  scale 2.0). The cart screenshot shows all five tabs with same-size icons
  and labels. Font scale is back at 1.0; emulator stopped and fixture
  removed.

### 12. App fonts: Inter for Latin, Noto Sans Thai for Thai

- **Before:** the Flutter app bundled no font; text used the platform
  default (Roboto and the system Thai fallback on Android).
- **Choice (user):** Inter + Noto Sans Thai, applied per character in both
  languages, so Thai screens keep English product names in Inter and
  English screens draw Thai shop names in Noto Sans Thai.
- **Change:** the variable fonts `Inter[opsz,wght].ttf` (877 KB) and
  `NotoSansThai[wdth,wght].ttf` (219 KB) and their OFL texts, downloaded
  from github.com/google/fonts (the repository ships them only as variable
  fonts), live in `frontend/assets/fonts/` and are declared in
  `pubspec.yaml`. `AppFonts` sets `fontFamily: 'Inter'` and
  `fontFamilyFallback: ['NotoSansThai']` in both themes (the light theme's
  own text theme too) and registers both licences on the licences page.
- **Test:** `app_fonts_test.dart`: every text style in both themes (and
  the primary text theme) uses Inter with the Thai fallback, the light
  theme keeps its heavier titles, and both licences are registered.
- **Checked on the web build:** Inter renders with its variable weights
  (regular body, bold and extra-bold headings), Thai text uses Noto Sans
  Thai, English product names on Thai screens stay in Inter.
- **Found, not caused by the fonts:** on the web build the Thai "อาหาร"
  category chip clips its last letter; a build without the new fonts
  clips it the same way.
- **Verified:** `dart analyze` clean, 538 Flutter tests and the
  deterministic journey pass; goldens unchanged (tests use the test font).
- **Not verified:** the fonts on a native Android or iOS build.

### 13. Cut-off Sort label and Thai category chip

- **Sort / Price:** the value wrapped onto a second line the field hid, so
  "Most relevant" showed as "Most" (Thai "เกี่ยวข้องที่สุด" as
  "เกี่ยวข้อง"): about 83 px were left beside the icon and arrow for
  about 105 px of text. The fields now use body-size text (14), a 40 px
  icon slot and less padding by the arrow (`CatalogToolbar.decoration`),
  and every menu label is one line with an ellipsis as the last resort at
  very large text (`CatalogMenuLabel`).
- **Thai chip:** not a wrap but the chip's overflow fade: the web build
  measures "อาหาร" a fraction narrower than it draws it, so its last letter
  faded out, and Thai marks reaching past the line box faded every Thai
  label at the bottom. Category chip labels are now one line, never wrap,
  and draw whole (`overflow: visible`).
- **Test:** `catalog_labels_test.dart` (EN and TH): chip labels are one
  line, unwrapped and unfaded; the shown sort and price values are one-line
  `CatalogMenuLabel`s with an ellipsis; the fields use body-size text.
- **Checked on the web build:** "Most relevant" and "เกี่ยวข้องที่สุด" show
  in full in light and dark mode; "อาหาร" is complete and no Thai chip
  label fades.
- **Verified:** `dart analyze` clean, 540 Flutter tests and the
  deterministic journey pass. Only these lines of `home_screen.dart` were
  committed (the version built from HEAD was analyzed and tested on its
  own); the other uncommitted edits in that file stay in the working tree.

## 2026-12-16 — Backend and database optimization

Plan, smallest to biggest: baseline, server limits and compression, load
shedding, query metrics, email queue, outbound resilience, query tuning,
caching, MongoDB client tuning, Docker, re-measure. Numbers for every step
are in [perf-log.md](perf-log.md).

### 0. Baseline measurement

- **Harness:** `backend/scripts/perf-run.ps1 -Label <name> [-Baseline <name>]`
  runs the disposable load stack with 50,000 products and later 200,000
  orders (`loadtest/seed-volume.js` clones documents the API created; that
  database only), three one-minute k6 scenarios (checkout at its usual rate,
  stress at 200 browse/s, and the new `loadtest/reads.js` read mix), the
  MongoDB profiler (queries over 50 ms) and container CPU/memory sampling.
  `loadtest/summarize.mjs` appends a section with changes against the
  baseline to `docs/perf-log.md`. `checkout.js` gained per-request-type
  latency export and a `BROWSE_MAX_VUS` setting.
- **Baseline findings:** MongoDB is the bottleneck (peak 1,145% CPU, about
  1 GB) while the API stays at 308% CPU and 17 MB. The admin sales report
  takes 4.5 s median (orders aggregations up to 2.7 s); 123 order and 118
  product queries are collection scans; catalog and search answer in about
  50-70 ms median with 50k products and deep pages cost more than first
  pages. At 200 browse/s every request queues (median 1.7 s) and checkout
  and buy-now hit the 15 s request timeout.
- **Harness bugs found and fixed while making it:** the seed's template
  lookup passed sort options as a projection (clones lost their seller and
  returned 404); the read script expected an array where the catalog answers
  `{items, meta}`; the stress run was capped at 80 virtual users; Windows
  PowerShell 5.1 aborted on docker's stderr progress and wrote JSON with a
  byte-order mark. The first two baselines were discarded.
- **Not committed:** raw k6 exports in `backend/loadtest/results/perf/`
  (the results folder is ignored); the numbers live in `perf-log.md`.

### 1. Server limits and response compression

- **Change:** the HTTP server bounds every phase of a connection: headers
  10 s, whole request 60 s (`HTTP_READ_TIMEOUT_SECONDS`, image uploads on
  slow networks), response `REQUEST_TIMEOUT_SECONDS` + 10 s
  (`HTTP_WRITE_TIMEOUT_SECONDS`), idle keep-alive 120 s, headers 1 MB.
  The chat event stream lifts the write deadline for its own connection
  (`http.ResponseController`). Request bodies are capped at 1 MB
  (`REQUEST_BODY_LIMIT_BYTES`, 413 `payload_too_large`); the three image
  upload routes keep their 10 MB limit. A stdlib gzip middleware compresses
  JSON/text responses of 1 KB or more for clients that accept gzip
  (`RESPONSE_GZIP`), never the event stream, PDFs or images. OpenAPI and
  both `.env` examples document it.
- **Harness:** k6 now sends `Accept-Encoding: gzip` like the real clients
  (`loadtest/http-gzip.js`); without it the first task-1 run measured no
  compression and was discarded. `perf-run.ps1 -MaxInFlight` sets the
  API's load-shedding cap (task 2) so this run measured task 1 alone.
- **Test:** unit tests for the body limit (declared and chunked bodies,
  exempt routes) and gzip (large JSON compressed and decodable, status kept,
  small/PDF/204/no-gzip untouched, event stream never held back);
  integration tests that a chat stream still delivers after a 1 s write
  timeout (it fails with the deadline line removed) and that a 1.9 MB image
  upload passes the 1 MB body limit while a large JSON body gets 413.
- **Result:** bytes on the wire fell 74% (checkout), 84% (stress) and 87%
  (reads). A Go benchmark puts gzip's cost at 0.044 ms per 20 KB catalog
  page (64 µs → 108 µs). The run's latency moved up 40-200% everywhere,
  including the untouched MongoDB-bound sales report (4.5 s → 9.8 s) while
  MongoDB's memory rose from 1.0 to 1.9 GB: that is run-to-run noise on a
  saturated workstation, not this change, so latency verdicts wait for the
  repeated runs of task 10.
- **Verified:** `go build`, `go vet`, all unit tests and the full
  disposable integration suite (MongoDB, S3 mock, Redis) pass.

### 2. Load shedding

- **Change:** `middleware.LoadShed` caps the requests one instance works on
  at once (`MAX_IN_FLIGHT_REQUESTS`, default 200, sized against the 100
  connection MongoDB pool). A request that finds no slot waits up to
  `LOAD_SHED_WAIT_MS` (200 ms) to absorb a burst, then gets 503
  `overloaded` with Retry-After instead of queuing until its timeout.
  Health checks, `/metrics` and chat event streams are exempt; refusals are
  counted in `http_requests_shed_total`. OpenAPI documents the response.
- **Test:** unit tests that a request past the cap waits the configured
  time then gets 503 with Retry-After while health checks still answer,
  that slots come back after the burst, that a waiting request takes a slot
  freed within the wait, and that 0 turns shedding off; the metric's
  exposition is tested too.
- **Result (stress run, 200 browse/s):** instead of queuing everything
  (task 1: median 2.3 s, checkout at the 15 s timeout), the instance
  answered in about 200 ms: 77.5% of stress requests were refused fast with
  503 and the accepted ones were quicker (product p95 −53%, search −37%,
  cart-add −49%). Throughput rose from 174 to 569 requests per second
  because refused clients get an answer at once. Checkout still reaches
  15 s: MongoDB itself is saturated, which tasks 6-8 address. The checkout
  scenario never reached the cap (0% failed), so its 64% slower p95 is the
  same machine noise as in task 1 (the read run moved 45% the other way).
- **Verified:** `go build`, `go vet`, the middleware, metrics, config and
  architecture tests in a worktree holding only this task; integration
  tests run with task 3 (integration servers leave shedding off).

### 3. MongoDB query metrics, traces and slow-command log

- **Change:** a driver command monitor (`adapter/mongodb/db/monitor.go`,
  no new dependency) times every application command: a
  `mongodb_command_duration_seconds` histogram and
  `mongodb_command_failures_total` per (command, collection) at
  `/metrics`; a child span under the request's trace (OpenTelemetry, which
  the API already used for HTTP), so traces show which query was slow; and
  a `slow mongodb command` warning with the trace context for commands over
  `MONGO_SLOW_COMMAND_MS` (100). Only command and collection names are
  kept, never the query (it can hold personal data). `db.Connect` takes
  `WithCommandMonitor`.
- **Harness:** each perf run now saves a `/metrics` snapshot and lists the
  MongoDB commands that cost the most total time.
- **Test:** collection extraction for find/aggregate/getMore and
  database-level commands; one test drives start/finish events through the
  monitor and checks the metric series, failure counts, span names,
  attributes and error status, the slow log (only the 120 ms command), that
  housekeeping commands are skipped and that a filter's email never reaches
  a span or log. A benchmark puts the cost at 0.74 µs per command.
- **What it showed:** over the three scenarios the product `aggregate`
  (catalog and search ranking) ran 19,287 times at 198 ms mean (3,810 s in
  total) and the product `find` 21,761 times at 113 ms (2,454 s); the
  orders `aggregate` behind the sales report averaged 1.3 s; `flash_sales`
  was read 27,394 times (once per shopper read, a cache candidate); 13,380
  transactions aborted (checkout contention). The read run's latency
  swung up again (sales report at the 15 s timeout) with a monitor costing
  under a microsecond: the machine noise noted in tasks 1-2.
- **Verified:** `go build`, `go vet`, all unit tests and the full
  disposable integration suite (with task 2) pass.

### 4. Emails through a queue

- **Problem:** account-code emails (password reset, email verification)
  went out over SMTP inside the request: the request waited on the mail
  server, and a password reset answered more slowly when the address had
  an account, which leaked whether it did.
- **Change:** `email.QueuedSender` wraps the configured sender: `Send`
  queues the message (keeping the request's trace values, not its
  cancellation) and returns at once; `EMAIL_QUEUE_WORKERS` (2) deliver
  with two retries (2 s, 10 s backoff, 20 s per attempt) and log failures
  without the address or body. A full queue (`EMAIL_QUEUE_SIZE`, 1000)
  falls back to sending in the request; once shutdown begins messages are
  sent directly, and Run delivers what is queued for up to 10 s first.
  The queue is in memory on purpose: code emails carry the code, which is
  stored only as an HMAC, so it must not be written to the database; a
  message queued when the process dies is lost and the user asks again. A
  sender injected by tests stays synchronous.
- **Behaviour change:** a verification email that cannot be delivered no
  longer fails the request (it is retried and logged instead).
- **Test:** Send answers in under 20 ms with a 300 ms mail server and
  delivery outlives the request's cancellation; retries until success; gives
  up after the last retry; shutdown delivers what is queued; a full queue
  and a message after shutdown send directly.
- **Result:** see perf-log `task-4-email-queue`: with local SMTP the reset
  for an existing account went from 9.5-10.1 ms to 7.3-7.6 ms median and
  the existing-vs-unknown gap from about 6 ms to 3.5 ms (the rest is the
  database write); with a real provider the saving is the provider's whole
  round trip.
- **Not done:** the remaining timing gap (storing the code) could be
  closed by doing equal work for unknown emails; the per-email rate limit
  already slows enumeration.

### 5. Outbound timeouts and circuit breakers

- **Problem:** Stripe used the SDK's 80 s timeout and two retries while
  checkout creates the payment intent inside a MongoDB transaction, so a
  hanging Stripe held requests, slots and transactions to the 15 s request
  deadline; the FCM push client had no timeout at all. A provider outage
  made every request wait again.
- **Change:** Stripe calls get 5 s per attempt and one retry; FCM 10 s. A
  stdlib circuit breaker (`adapter/resilience`) wraps both: after 5
  consecutive provider failures (no answer, timeout, 5xx, 429; never a
  declined card, a bad request, a rejected device token or the caller
  cancelling) it refuses calls for 30 s, then lets one probe through. An
  open Stripe circuit answers `domain.ErrPaymentProviderUnavailable`,
  mapped to 503 `payment_provider_unavailable` with Retry-After: 30 (in
  OpenAPI); an open FCM circuit leaves notifications pending for the push
  worker's next round. `circuit_breaker_open{provider}` is exported.
- **Test:** breaker unit tests (opens after the threshold without calling,
  business errors and broken runs do not open it, a failed probe reopens and
  a successful one closes, one probe at a time); the Stripe gateway and the
  FCM sender each stop calling a failing fake after 5 failures; failure
  classification for declines, cancellations, 4xx, 429, 5xx and network
  errors; the 503 mapping.
- **Result:** see perf-log `task-5-outbound-resilience`: a checkout during a
  Stripe hang fails after about 10 s instead of the full 15 s deadline,
  and once the circuit opens checkouts fail at once with a retryable 503
  instead of each waiting.
- **Not verified:** against the real Stripe and FCM services (no keys
  here); the breaker was exercised with fakes.

### 6. Query tuning

- **Problem:** `explain()` on the load-test volume (50,000 products,
  200,000 orders) showed the storefront's newest-first page sorting the
  whole product collection in memory (COLLSCAN: `{created_at: -1}` cannot
  give the `_id` tiebreak), the same for category pages, every unfiltered
  page total (`CountDocuments({})`, an aggregation over all documents: the
  whole catalog, or 200,000 orders per admin order page), and the sales
  report's "paid in the window, or created in it before `paid_at` existed"
  match walking all 200,000 orders (774 ms per query; the report runs six).
- **Change:** migration v31 (`query_tuning`) adds
  `product_catalog_newest {created_at, _id}`,
  `product_catalog_category {category, created_at, _id}`,
  `sales_orders_paid_created {payment_status, paid_at, created_at}` and
  `sales_orders_cancelled_updated {status, cancelled_at, updated_at}`, and
  drops the four indexes they extend (prefixes, so nothing loses an index).
  The report's shared condition (`payment_status`, `status`) is now
  repeated inside each `$or` branch (`timedMatch`): left beside the `$or`,
  the planner kept choosing the payment/created index and read every
  order; per branch it bounds both by the new index (one aggregate 709 ms →
  137 ms on 200,000 orders). Unfiltered lists (catalog, admin products and
  orders, the admin order desk) take their total from
  `EstimatedDocumentCount` (collection metadata); filtered totals still
  count exactly.
- **Not changed, on purpose:** keyset paging. With the indexes, MongoDB
  skips over index keys before fetching, so page 400 of the catalog reads
  8,000 keys and 20 documents (3 ms); every client pages by number, so a
  cursor would only add a second contract. Projections were left out too:
  the list responses are the full product and order objects the clients
  decode. Capping filtered counts would break `total_pages`.
- **Test:** an integration test (`TestHotQueriesNeverCollectionScan`) runs
  19 storefront, admin-list and sales-report reads through the real
  repositories on a migrated database, records every find, aggregate and
  count they send and explains each one: none may plan a COLLSCAN. With v31
  switched off it fails on the catalog and admin product pages. Unit tests
  cover the empty-filter check and that `timedMatch` repeats the shared
  condition in both branches.
- **Result:** see perf-log `task-6-query-tuning` (against task 3, the last
  full run). Read scenario p95: catalog page 1 422 → 4.3 ms, deep page
  635 → 9.1 ms, admin order pages 699-839 → 8-47 ms, sales report 15 s
  (timeout) → 2.7 s; slow queries 706 → 311. Browse-load catalog p95 178 →
  6 ms. MongoDB's product `find` mean 113 → 12.6 ms. Still slow: the
  relevance-ranked search aggregate (244 ms mean under stress: it ranks
  every matching product with regular expressions; caching is task 7) and
  the sales report under the stress mix (each aggregate still reads the
  window's ~17,000 orders). One run each, on a noisy desktop: the stress
  scenario's login/register moved +50-200% with no code on that path.
- **Verified:** `go build`, `go vet`, unit tests and the full disposable
  integration suite.

### 7. Caching and ETags

- **Problem:** every shopper product read queried `flash_sales` (27,000-40,000
  finds per run), and identical public catalog, product and storefront
  reads each went to MongoDB.
- **Change:** `CachedFlashSales` serves `ActiveForProducts` from a
  snapshot of the running sales (`FLASH_SALE_CACHE_TTL_MS`, 3 s). Reads
  inside a transaction (checkout pricing) skip it, and writes made through
  this instance drop it. `middleware.ResponseCache` caches the
  viewer-independent public GETs (catalog, product, reviews, questions,
  sellers, storefront products/vouchers, flash sales) by URL for
  `PUBLIC_CACHE_TTL_MS` (5 s, at most `PUBLIC_CACHE_MAX_ENTRIES` = 2000, 512 KB
  each). Concurrent misses for the same URL share one handler run, only
  200 responses are stored, and every response carries an ETag with
  `Cache-Control: no-cache`, so `If-None-Match` gets a 304 (also when the
  TTL is 0). A successful write under `/products`, `/sellers`, `/seller/`,
  `/admin/` or `/users/seller-` empties this instance's cache. Other
  instances catch up within the TTL, so stock and counts on public pages
  can lag by up to 5 s (checkout re-checks stock in its transaction).
  `cache_requests_total{cache,result}` is exported. Both are in OpenAPI
  (`IfNoneMatch`, `NotModified`) and the `.env` examples.
- **Test:** middleware unit tests (repeat hits, query-keyed, expiry, 304
  for a matching ETag, revalidation with TTL 0, errors never stored, only
  catalog writes invalidate, 20 concurrent misses → 1 handler run, entry
  bound). A flash-sale integration test checks 5 reads → 1 load, a sale
  starting inside the snapshot window, that a transactional read bypasses
  the snapshot, that a cancel drops it, and that TTL 0 disables it.
- **Result:** see perf-log `task-7-caching` (against task 6). The public
  cache answered 44,109 requests from memory and missed 281 (99.4% hits).
  Peak MongoDB CPU dropped from 1,067% to 334%. The stress run went from
  38% shed (503) requests to none at 745 requests/s, with stress catalog
  p95 661 → 1.4 ms and checkout p95 10.6 s → 64 ms. Product `aggregate`
  and `flash_sales` find left the top-ten command list. With browse reads
  gone from the database, checkout itself became the main load: 29,000
  aborted transactions (contention), which is not fixed here. The load test
  repeats a few URLs, so real traffic with more varied searches would hit
  the cache less. The sales report (admin-only, not cached) is unchanged at
  about 1.7 s median.
- **Verified:** `go build`, `go vet`, unit tests and the full disposable
  integration suite.

### 8. MongoDB client tuning

- **Problem:** the client ran on driver defaults: no wire compression,
  pooled connections never retired, two connections opened at a time, and
  no client timeout. Without a client timeout the driver does not send
  `maxTimeMS`, so when a request hit its 15 s deadline MongoDB kept
  running the abandoned query (the sales report's aggregates under load).
  The sales report also shared the 15 s budget of ordinary requests.
- **Change:** `db.WithClientTuning`: `MONGO_COMPRESSORS` (default
  `snappy`; `none` turns it off), `MONGO_MAX_CONN_IDLE_SECONDS` (300),
  `MONGO_MAX_CONNECTING` (4) and `MONGO_OPERATION_TIMEOUT_SECONDS` (30).
  With the timeout set, each command carries its context's remaining time
  as `maxTimeMS`. `middleware.TimeoutWithOverrides` gives
  `GET /admin/sales` its own deadline (`REPORT_REQUEST_TIMEOUT_SECONDS`,
  30; a zero override keeps the default). The HTTP write timeout now
  outlasts the longer budget. The perf harness records MongoDB's network
  and compression counters, and the load stack takes
  `PERF_MONGO_COMPRESSORS`.
- **Test:** unit tests for the option mapping (and that zero tuning keeps
  driver defaults), the per-route deadline including a zero override, and
  the config defaults. The integration suite now connects with the
  production client options, so transactions and cursors run under the
  operation timeout and compression. A first suite run caught the
  zero-override case: the hand-built test config gave `/admin/sales` an
  already-expired deadline.
- **Result:** see perf-log `task-8-mongo-client` and its compressor table.
  snappy carries 28% fewer bytes from MongoDB to the API (14% the other
  way) at no memory cost. zstd saves 39%/26% but raised the API's peak
  memory from 36 MiB to 187-358 MiB, which is why it is not the default.
  Latency is unchanged within noise on one host: the gain is bandwidth when
  MongoDB is across a network.
- **Not verified:** whether `maxTimeMS` actually stopped server work on a
  real cancellation was not measured separately (the driver behaviour is
  documented; the suite shows nothing broke with it on).

### 9. Docker: build cache, pinned images, limits, roles and replicas

- **Problem:** every image build recompiled the whole dependency tree;
  `docker-compose.yml` used `mongo:7` and `:latest` for Prometheus, Grafana
  and Jaeger; no container had CPU or memory limits (and Go does not read
  a container's memory limit); and one process type ran HTTP and every
  background poller, so API replicas would each run all the pollers.
- **Change:**
  - `backend/Dockerfile` keeps Go's module and build caches in BuildKit
    cache mounts.
  - Compose images are pinned: `mongo:7.0.50`, `prom/prometheus:v3.5.0`,
    `grafana/grafana:12.1.0`, `jaegertracing/all-in-one:1.70.0`, plus
    `redis:7.4-alpine` and `nginx:1.28.0-alpine` in the new override. Every
    tag was checked to exist.
  - CPU and memory limits: MongoDB 2 CPUs / 2 GiB, API 1 CPU / 512 MiB with
    `GOMEMLIMIT=400MiB`, all overridable by env. GOMAXPROCS follows the CPU
    limit on its own since Go 1.25.
  - `APP_ROLE`: `all` (default, unchanged behaviour), `api` (HTTP plus the
    process-local chat-stream and email-queue workers) or `worker` (adds the
    database pollers: fanout, reservation expiry, restock alerts, refund
    reconciliation, push, backfills; serves only `/healthz`, `/readyz` and
    `/metrics`). `Application` now separates `Workers` from
    `BackgroundWorkers`.
  - `docker-compose.scale.yml` runs `API_REPLICAS` (2) API replicas behind
    nginx (`loadbalancer/nginx.conf`: re-resolves the replicas every 10 s,
    retries only safe requests on another replica, unbuffered chat event
    streams), one worker, and Redis for shared rate limits, chat events and
    the stream cap.
- **Start-up races found by the scale check, both fixed:**
  - Migrations: two replicas applied the same version and the second exited
    on a duplicate `schema_migrations` record. `RunMigrations` now holds a
    lease lock (`schema_migration_lock`, 2 min lease, taken over when
    expired): one instance migrates, the others wait and then find
    everything applied.
  - Demo seeding: concurrent demo-user creation treats "email already
    registered" as done, and the demo catalog seeds only outside the `api`
    role.
- **Test:** `forRole` unit test (workers and routes per role); config
  default and case-insensitivity for `APP_ROLE`. A migration-lock
  integration test runs three instances' migrations at once on a fresh
  database: all succeed, each version is recorded once and the lock is
  released. With the lock removed the same test fails with the duplicate
  key error. The nginx config passes `nginx -t`, and the compose files pass
  `docker compose config`.
- **Result:** see perf-log `task-9-docker`. A rebuild after a Go edit takes
  6 s instead of 36 s. The scaled stack came up healthy, and requests split
  evenly across the replicas.
- **Not verified:** chat streams through nginx (configured, not exercised);
  Prometheus still scrapes `backend:8080` as one target, so with replicas
  it sees whichever replica DNS returns (per-replica scraping needs DNS
  service discovery); the load test still runs one API container (as
  before, for comparable numbers). Pinning `:latest` to fixed versions may
  move Prometheus, Grafana and Jaeger to older or newer releases than the
  last pulled `:latest`.

### 10. Re-measure

- **Method:** `scripts/perf-run.ps1` three times for the code before the
  plan (`f3835f7`) and three times for the final code (`1c9bc3a`),
  interleaved and each built from a clean worktree with the current
  harness. The before/after table compares medians of p95 (perf-log
  `task-10 final before/after`). Raw runs are `task-10-baseline-{1,2,3}`
  and `task-10-final-{1,2,3}` in `backend/loadtest/results/perf/`.
- **Result (median p95, before → after):**
  - storefront catalog under the normal mix: 155 → 1.95 ms;
  - checkout: 94.6 → 53.8 ms;
  - under the 200/s stress mix:
    - throughput: 165-224 → 733-755 requests/s, 0.6-0.8% failed → 0%;
    - checkout: 15.6 s (timeouts) → 59 ms;
    - catalog: 2.7 s → 1.3 ms;
  - read scenario:
    - admin order pages: 175 → 8.5 ms;
    - deep catalog page: 178 → 6.4 ms;
    - sales report: 4.8 s → 0.47 s;
  - slow queries per read run: 460-685 → 169-174;
  - peak MongoDB CPU: about 1,150% → about 300%.
- **Noise:** the third pair ran about 30-60% slower on both sides (the
  desktop, not the code). Medians and the interleaving absorb that, and no
  row changed direction between pairs. The cache figures depend on the load
  test's repeated URLs.
- **Still open:**
  - checkout contention (about 29,000 aborted transactions per run);
  - the relevance-search aggregate when uncached;
  - the sales report at 0.4-0.9 s;
  - a real Stripe/FCM run.

## 2026-12-17 — CI: tab-bar goldens made on Linux

- **Problem:** the frontend workflow failed on every push since the
  tab-bar goldens (tab bar task 8). The images were made on Windows, and on
  the Linux runner they differed by 1.09% (light, dark) and 0.78% (Thai at
  200%), over the 0.5% tolerance. Reproduced with Flutter 3.50.2 on Linux in
  Docker: the difference is only the left and right edge columns of the
  test font's blocks (labels and icon squares). Windows and Linux place
  them at different sub-pixel positions, so the edges anti-alias
  differently. Layout, colours, gradient, shadow and badges matched.
- **Change:** the three images are regenerated on Linux, and the tests run
  only on Linux (skipped elsewhere, with the reason in the file). The
  tolerance is cut from 0.5% to 0.1% (about 38 pixels), since Linux renders
  them identically run after run. `frontend/scripts/update-goldens.ps1`
  regenerates them (or checks them with `-Check`): it runs Flutter on Linux
  in a throwaway Docker container (Flutter cached in the `flutter-cache`
  volume) against a copy of the working tree, so the container never
  writes into the Windows `.dart_tool`, and copies the images back.
- **Verified:** on Linux (Flutter 3.50.2), against `HEAD` plus this change:
  the CI format check on the test, `dart analyze` (no issues), 540 unit and
  widget tests and the deterministic journey pass. The Windows-made images
  fail `-Check` with exactly CI's numbers. Two regenerations in separate
  containers, and one from a clean `HEAD` export, produced byte-identical
  images. On Windows the three tests are skipped. CI itself was not run
  before committing.

## 2026-12-17 — Local work committed per section

Uncommitted work from the working tree, committed one section at a time
(the UI screenshot dump, `.sonar-config.json` and the handoff notes stay
out).

### 1. Admin sales report: returns per shop

- **Change:** `GET /admin/sales` adds `totals.units_returned` and
  `shop_returns` (up to 10 shops, most returned units first): of the units in
  a shop's orders paid in the range (refunded ones included), how many came
  back in returns not declined or cancelled, with the rate in basis points
  (half up). Returns count by their order's paid date, like seller analytics.
  New `SalesReportRepository.ShopReturns`; OpenAPI updated.
- **Verified:** `go build`, `go vet` and `go test ./...` pass; the disposable
  MongoDB integration suite (including the new returns case) passed on the
  working tree earlier the same day.

### 2. Angular Sales tab: returns per shop

- **Change:** the Sales tab shows the returned-units total and a table of the
  shops with the most returned units (units sold, returned, rate), read from
  the report's new `shop_returns`. Store, models, mock API and e2e updated.
- **Verified:** `npm run check:architecture`, `check:types`,
  `test:coverage` (146 tests), `build` and `e2e:ci` (10 passed, the
  real-backend case skipped) pass.

### 3. Flutter lint backlog: five more rules on

- **Change:** `avoid_global_state`, `avoid_assigning_to_static_field`,
  `riverpod_read_init_state`, `avoid_frame_deferral` and
  `l10n_notifier_localized_copy` leave the disabled list in
  `analysis_options.yaml`. The mutable statics went: the active API address
  is the `ActiveApiBaseUrl` provider (`resolveMediaUrl` takes it), and the
  global `AppLanguage` is gone, so `friendlyError` takes the screen's
  localizations. Sign-out messages are a `SignOutReason` the login screen
  localizes (new EN/TH strings), and catalog sorting is a `CatalogSort`
  entity. The Notifications screen no longer reloads after its first
  frame (the deferral the rule flags), so `notifications_screen_test.dart`
  is removed: the tab shell already reloads the list when the tab opens,
  covered by `main_navigation_shell_test.dart`.
- **Verified:** `dart analyze` (no issues), the CI format check and
  `flutter test --exclude-tags integration` (537 passed; the three
  tab-bar goldens skip on Windows) pass on the working tree. The
  integration journey and native Android were not rerun.

### 4. One-click debugging in VS Code

- **Change:** `.vscode/launch.json` and `tasks.json` start the Flutter app
  after `scripts/vscode-debug-prepare.mjs` prepares the stack: it creates
  `backend/.env` from the example only when absent, creates the
  `.git/java-sockets` folder the Windows Gradle workaround needs, starts
  `docker-compose.yml` with `docker-compose.debug-mock.yml` (mock payments,
  `log` email and push, demo users and catalog) and can reset the database
  or cold-boot the emulator. Workspace Dart settings and the DevTools options
  file are included; the README describes it.
- **Verified:** the script parses (`node --check`) and the layered Compose
  file validates (`docker compose config`). The launch configurations were
  not run from VS Code here.

## 2026-12-23 — Observability: logs, dashboards and alerts

Ten tasks, small to big. The log store is Grafana Loki with Grafana Alloy as
the collector (Promtail reached end of life in March 2026), next to the
Prometheus, Grafana and Jaeger services already in the `monitoring` profile.

### 1. Log level and log rotation

- **Problem:** the log level was fixed at info, and Docker kept container
  logs without a size limit.
- **Change:** `LOG_LEVEL` (debug, info, warn, error; default info; an unknown
  value warns and falls back). It applies once the configuration has loaded,
  so configuration problems always show. Every service in
  `docker-compose.yml` and `docker-compose.scale.yml` keeps at most 5 log
  files of 10 MB.
- **Verified:** config unit tests, and `docker compose config` shows the
  limit on all eight services of the scaled stack.

### 2. Request and trace ids on every log line

- **Problem:** only three log calls attached `request_id` and `trace_id`; the
  other ones (slow MongoDB commands, email retries, workers) used plain
  `slog`, so searching for the reference a user quotes missed them.
- **Change:** the JSON handler adds `request_id`, `trace_id` and `span_id`
  from the context itself, so every `slog.…Context(ctx, …)` call has them;
  `observability.Logger` is gone. The 32 calls that had a context but did
  not pass it now do, and golangci-lint's `sloglint` (`context: scope`)
  fails on new ones.
- **Verified:** handler unit tests, `go test ./...`, `go vet` and
  golangci-lint (0 issues).

### 3. Scraping every replica and the worker

- **Problem:** Prometheus scraped the one address `backend:8080`. In the
  scaled stack that is a random API replica, and the worker process was not
  scraped at all. API replicas run no fanout worker and report its last poll
  as 0, so the "worker stalled" alert was bound to fire on a healthy stack.
  `up == 0` also never fires for a stopped container: it leaves Docker's DNS
  and its series ends.
- **Change:** DNS discovery of `backend` and `worker` with a `service`
  label. The stalled alerts take the newest poll of any instance, "backend
  down" is the absence of an answering API, and a new
  `EcommerceInstanceUnreachable` names a single hanging instance.
  `monitoring/check.sh` runs the validators and the new rule tests
  (`alerts.test.yml`). `monitoring/stack.sh` runs the scaled stack plus
  monitoring as a disposable project on ports 18100-18103, without reading
  `backend/.env`.
- **Verified:** the rule tests, and on the running disposable stack all three
  processes are scraped, the API replicas report 0 and no alert fires.

### 4. Log store: Loki and Alloy

- **Change:** the `monitoring` profile gains Loki (one process, local
  storage, 14-day retention) and Alloy, which reads container logs from the
  Docker API. Labels are `service`, `level` and `instance`; `request_id`
  and `trace_id` are structured metadata, since a label per request would
  give Loki a stream per request. Only this Compose project's API, worker,
  load balancer and Redis are collected. MongoDB is left out on purpose: its
  slow-query lines contain whole queries with personal data. Loki has no
  login, so it publishes no port and is read through Grafana, which now has
  a health check. The `monitoring` workflow runs `monitoring/check.sh`.
- **Verified:** Loki's and Alloy's own validators; on the disposable stack a
  request's line is found by its `trace_id` and by its `request_id` through
  Grafana. The retention settings load, but no log has reached 14 days here.
- **Note:** Alloy needs the Docker socket, which gives control of Docker even
  mounted read-only. A production platform should use its own collector.

### 5. Links between logs and traces

- **Change:** in Grafana an opened log line links to its Jaeger trace and to
  the other lines of its request, and a span links to the logs of its trace.
  The data sources have fixed uids so dashboards can name them. The runbook
  has the Loki queries and explains why a `trace_id` can lead to no trace
  (sampling).
- **Verified:** both links are provisioned, and the queries behind them return
  the request's line from Loki and its HTTP and MongoDB spans from Jaeger.

### 6. No secrets or addresses in logs

- **Problem:** stored logs are searchable for days, and errors carry personal
  data: MongoDB's duplicate-key error quotes the email, a mail server's
  refusal quotes the recipient, a failed dial can quote a URI's password.
- **Change:** the JSON handler masks every line, whichever call wrote it.
  Emails become `t***@example.com`; URI credentials, Stripe keys and client
  secrets, JWTs and bearer tokens become `[REDACTED]`, as do attributes
  named password, token, secret, phone or address. The error text on
  MongoDB spans is masked the same way. Only the development `log` email
  provider writes its message as it is (that is its purpose; production
  rejects it).
- **Verified:** unit tests per pattern and for a whole line, including nested
  groups and wrapped errors.
- **Not covered:** a phone number or street address inside free text, and
  fields of a struct logged as a whole.

### 8. Worker, payment, email and provider metrics

- **Problem:** `/metrics` covered HTTP, MongoDB and two of the five workers. A
  payment event that could not be applied, an email that was given up or a
  slow Stripe call was visible only to someone reading the logs.
- **Change:** `worker_last_poll_unixtime` and `worker_items_total` for all
  five workers, `payments_total` (paid, failed, mismatch, error; counted once,
  after the commit), `emails_total`, `email_queue_depth`, and
  `provider_request_duration_seconds` with `provider_request_failures_total`
  for Stripe, FCM and SMTP. Workers report through a `WorkObserver` port, so
  the application layer still knows nothing about Prometheus. Labels are fixed
  names, never ids. Checkout results were already in `http_requests_total`.
- **Done before task 7**, whose dashboard shows these numbers.
- **Verified:** unit tests for every package, `go vet`, golangci-lint 0
  issues; the metrics of all five workers and of a sent email on the
  disposable stack. The full integration suite passes; only the Stripe test
  skips without keys.
- **Seen once:** in an earlier full run `TestSellerPayoutsFromDeliveryToRefund`
  got a 403 for a signed-in seller. It then passed 36 repeats and the next
  full run, so the cause is unknown; see the finding under task 10.

### 7. Grafana dashboard in the repository

- **Change:** "E-commerce overview" is provisioned from
  `monitoring/grafana/provisioning/dashboards/overview.json`: current health,
  API, MongoDB, sales, workers and providers, logs, and process panels. One
  colour per series everywhere; red and orange thresholds match the alerts.
  It is read-only in Grafana so that the file stays the only source.
  `check.sh` checks its JSON, panel ids and data sources.
- **Verified:** opened in a browser on the disposable stack: no panel reports
  an error, and the health, MongoDB, worker, log and process panels show data.
  A demo order appears under payments, work done and emails.
- **Limit:** the first checkout with a new status after a start draws as 0:
  the counter appears with its first request, and Prometheus measures growth
  only from the second sample on.

### 9. Alert delivery, new alerts and a step for each

- **Problem:** alerts were evaluated, and nobody was told.
- **Change:** Alertmanager joins the `monitoring` profile, groups by alert,
  repeats critical ones hourly and keeps the follow-on alerts quiet when the
  whole API is down. Eight new alerts: payment not applied, provider
  failing, emails not delivered, worker stalled, worker items failing,
  requests refused, slow MongoDB, monitoring down. All 17 link to their own
  runbook section, and `check.sh` fails when one has none.
- **Open:** the receiver is a local mailbox (Mailpit). The team's real Slack,
  Discord or email address goes in `monitoring/alertmanager/alertmanager.yml`.
- **Verified:** all validators (`monitoring/check.sh`) and rule tests; with
  one API replica paused, the alert email arrived in the mailbox after 158 s.
- **Verified later:** all eight new alerts fired on a running stack (see
  "Every new alert fired on purpose").

### 10. Traces for workers and providers, and a failure drill

- **Change:** each worker item is its own trace, so its log lines share a
  `trace_id`; each Stripe, FCM and SMTP call is a span in the trace that
  caused it. Error text on spans is masked like log lines. Empty polls get no
  trace. `node monitoring/drill.mjs` breaks the disposable stack on purpose
  and checks that the monitoring leads to the cause.
- **Verified:** unit tests for the spans (parent, own trace per item, shared
  `trace_id`, masked errors). In the drill a password-reset email appears in
  its request's trace; with MongoDB paused, the `trace_id` of the failed
  response finds the error line in Loki and the 15 s MongoDB span in
  Jaeger, the API recovers by itself, and customers are served with one
  replica paused.
  The complete drill passes on a fresh stack, including a demo purchase, the
  alert email (140 s) and no whole address of a demo user in the logs.
- **Not verified:** a trace of a real Stripe or FCM call.
- **Found (fixed next):** while MongoDB hangs, signed-in requests answer 403
  "account is not allowed to perform this action" instead of 500, because
  `middleware/auth.go` treats a failed account lookup as a banned account (a
  unit test expects this). The error is not logged, and the 5xx alert does
  not count these requests.

### 11. A failed account lookup is a server error, not a ban

- **Problem:** `Authenticated` and `RequireRole` answered 403 "account is not
  allowed to perform this action" for any error from the account lookup. In a
  database outage every signed-in customer looked banned, nothing was
  logged, and the 5xx alert stayed quiet.
- **Change:** the lookup error is attached to the request log and answered
  with the generic 500. Banned, missing and deleted accounts answer as
  before, and access is still refused either way.
- **Verified:** unit tests for both guards (status, logged cause, nothing
  leaked), `go vet`, golangci-lint 0 issues, the full integration suite
  (the Stripe test skips without keys), and the complete drill, which now
  also sends a signed-in request while MongoDB hangs: 500.
- **Found (fixed next):** when an API replica hangs without closing its
  connections, a request sent to it waits 60 s before nginx tries the other
  one (`proxy_read_timeout` in `loadbalancer/nginx.conf`). In this drill run
  "customers are still served" took 60 s; in the earlier runs the request
  happened to reach the healthy replica.

### 12. A frozen replica costs a customer 20 s, not 60 s

- **Change:** `loadbalancer/nginx.conf` gives up on a replica after 3 s without
  a connection and 20 s without an answer, then tries the other one. 20 s
  stays above the API's own 15 s request deadline, so slow requests are not
  cut off; the admin sales report (30 s deadline) gets 35 s, and chat streams
  keep theirs. Raise these limits when raising `REQUEST_TIMEOUT_SECONDS` or
  `REPORT_REQUEST_TIMEOUT_SECONDS`.
- **Verified:** `nginx -t`, and the complete drill. With one replica frozen it
  now sends six requests at once and fails when one takes over 25 s: three
  met the frozen replica, and the slowest was answered in 20.0 s.
- **Limits:** only requests that are safe to repeat move to the other
  replica; a POST such as a checkout gets a 504 after 20 s, and the
  customer has to try again. The 3 s and 35 s limits were not triggered in a
  test.

## 2026-12-23 — Reliability, recovery and security

Ten follow-ups to the observability work.

### 1. The load balancer answers errors like the API

- **Problem:** when no API instance answered, customers got nginx's HTML
  page instead of the API's `error`/`code`/`request_id`. nginx also replaced
  the `X-Request-ID` the apps send, so the reference a customer quotes found
  nothing in the logs, and it logged no failed request itself.
- **Change:** 413, 502 and 504 made by nginx use the API's envelope
  (`payload_too_large`, `service_unavailable`, `gateway_timeout`). A valid
  client id is kept, by the API's own rule. Requests without an answer are
  logged as JSON with that id; the API's own answers pass through unchanged.
- **Verified:** `loadbalancer/test.sh` (new, also in CI) against a frozen
  and a missing API: envelope, content type, reference in the log, unsafe
  id replaced.
- **Not covered:** these answers carry no CORS headers, so a dashboard on
  another origin still sees only a network error.

### 4. The integration suite in under a minute

- **Problem:** `scripts/test-integration.ps1` ran the 63 `internal/app` tests
  one after another on a disk database; on this busy computer it hit Go's
  10-minute limit, and a failure lost its output in a pipeline.
- **Change:** those tests run in three parallel parts beside the other
  packages, with the disposable MongoDB in memory (in CI too). The script
  checks that every listed test reported a result, and keeps the full
  output of a failed run.
- **Found and fixed:** test databases were named by the clock, and parallel
  parts could get the same name and drop each other's database. This
  may also be behind the single 403 of `TestSellerPayoutsFromDeliveryToRefund`
  noted in the observability work (a dropped account gives one), but that run
  was not examined for it.
- **Verified:** two complete runs in a row pass, 46 s and 44 s with starting
  and removing the containers; the Stripe test skips without keys.

### 3. Security scans in CI

- **Problem:** CI scanned Go and npm packages, but nothing looked for leaked
  secrets or at the Docker images, and nothing proposed updates. The API
  image was built on Alpine 3.20, which gets no more fixes.
- **Change:** a `security` workflow runs `scripts/security-scan.sh`: secrets
  in the whole git history, and the API image (blocks on high or critical
  holes that an update fixes). Every Monday it also reports on the images
  the stack only runs. Scanners are pinned by digest. Dependabot opens
  grouped weekly update pull requests for Go, npm, Flutter, Docker and
  Actions. The API image is on Alpine 3.24 and installs package fixes when
  built; nginx moved from 1.28.0 to 1.30.9.
- **Found and fixed:** even Alpine 3.24 as published carried known high
  severity holes in OpenSSL and BusyBox.
- **Verified:** both blocking scans pass here: 211 commits, no real secret
  (two made-up test values are excepted by their exact text), no fixable
  hole in the API image. The disposable stack runs on both new images.
- **Not verified:** the workflow and Dependabot on GitHub, which start after
  a push. The report on the service images was not run here.

### 5. MongoDB backups that are proven to restore

- **Problem:** nothing backed up the database, and no steps existed to get it
  back.
- **Change:** an opt-in `backup` service (`--profile backup`) copies the whole
  server at one moment every day, restores the copy into a throwaway server
  and keeps it only if it came back complete. Backups expire after 14 days,
  never the newest three. A restore checks the file first and needs an
  explicit flag. The container turns unhealthy without a recent backup.
  Steps for a real loss are in `docs/backup-and-restore.md`.
- **Verified:** `backup/test.sh` (new, also in CI): 20,000 orders and running
  sales are backed up, the database is dropped and comes back with sales
  matching stock, its unique index and validator; a truncated file is
  refused; expiry and file modes.
- **Open:** the service is not turned on anywhere, and by default it writes to
  the same disk as the database: set `BACKUP_PATH`. A stale backup shows as an
  unhealthy container, not as an alert. Uploaded images are not covered.

### 6. A retried checkout never orders or pays twice

- **Problem:** the load balancer gives up on a slow request after 20 s, so an
  app can miss the answer to a checkout that did succeed. Simultaneous
  retries were already safe. Two other cases were not: a checkout that was
  paid was answered "reservation has expired" once its time had passed,
  inviting a second purchase; and a cancelled checkout was replayed as
  payable, so the app could not buy the same thing again until restarted.
- **Change:** repeating a paid checkout returns it with `payment.status`
  `paid`, and the app shows that order without asking for payment again.
  Repeating a cancelled or expired one answers 409 `checkout_closed` (new),
  and the app then starts a new checkout with a new key. Paying an unpaid
  order from its own page frees its key.
- **Verified:** a new integration test sends six identical buy-now and cart
  checkouts at once (one order each, stock taken once), then retries the paid
  and the cancelled one; it failed before the fix. The complete integration
  suite, 540 Flutter tests and `go vet` pass.
- **Left:** keys live in memory. If the app is closed while a buy-now answer
  is outstanding, buying again makes a second, unpaid order, which expires by
  itself. Not tried through the load balancer or on a device.

### 7. Payments whose webhook never arrives

- **Problem:** an order became paid only through Stripe's webhook. If that
  notice was lost, the customer had paid but the order stayed unpaid and its
  stock reserved, for ever.
- **Change:** when Stripe refuses to cancel an intent because it has the money,
  the API now asks for the payment itself and settles the order, with the
  webhook's own checks (amount, currency, one transaction). This happens when
  the reservation runs out, and at once when the customer taps pay again,
  cancel, or repeats the checkout. Such a payment is counted as `recovered`,
  and a new warning alert says that webhooks are not arriving.
- **Verified:** unit tests for all four ways in, each followed by the late
  webhook (one settlement); a wrong amount settles nothing; the adapter
  against stubbed intents; the complete integration suite; lint; the alert's
  rule test.
- **Not verified:** against Stripe itself (no test keys here). A payment that
  stays "processing" at Stripe still waits, as before.

### 7b. An API that says "busy" no longer takes the whole shop offline

- **Found by the alert drill (step 2):** the API answers 503 when it is
  overloaded or when Stripe is down. nginx counted each 503 as a broken
  replica; after a few, all replicas were "down" and every request, payment
  webhooks included, got 502 for ten seconds, again and again.
- **Change:** nginx passes the API's 503 on as the answer it is. It still
  tries another replica when one cannot be reached or hangs (reads only).
- **Verified:** `loadbalancer/test.sh` has two replicas that answer 503: the
  old configuration turned 7 of 12 answers into 502, the new one none.
- **Trade-off:** a read refused by one busy replica is no longer tried on
  another; the customer gets the 503 with `Retry-After`.

### 8. Two-step sign-in for administrators

- **Problem:** a stolen admin password was enough to refund, ban, record
  payouts and manage other admins.
- **Change:** an administrator can add an authenticator app in the dashboard's
  Users tab. Signing in to the dashboard or the app then also needs its
  6-digit code or one of ten one-time recovery codes. An admin manager can
  reset a colleague who lost both, with their own password and a reason.
  Turning it on, off or resetting it is audited.
- **Safety:** a code works once, even when sent several times at once; ten
  tries per 15 minutes; the key is encrypted and recovery codes are hashed in
  the database; an unfinished setup locks nobody out.
- **Verified:** RFC 6238 test values; integration tests with an independent
  authenticator (whole life cycle, reuse, guessing, reset); 66 integration
  tests, 541 Flutter tests plus the journey, 148 Angular tests, build and
  browser tests; lint.
- **Left:** it is voluntary, not enforced. The key is typed in, there is no QR
  code. Sessions from before it was turned on stay signed in. Not tried with
  a real authenticator app or on a device, and no browser test covers it.

### 2. Every new alert fired on purpose

- **Problem:** the eight alerts added in the observability work had only been
  checked for syntax; whether a real fault reaches the mailbox was unknown.
- **Change:** `monitoring/alert-drill.mjs` causes each fault on the disposable
  stack (Stripe and mail unreachable, a payment with a wrong amount, slow and
  then frozen MongoDB, too many customers, no log collector) and waits for the
  emails. All eight also have rule tests now.
- **Found:** `EcommerceSlowDatabase` stays silent when MongoDB hangs completely,
  because no command is sent then; the runbook says which alerts report that.
  The drill also exposed the load balancer fault fixed in 7b.
- **Verified:** all eight emails arrived in one run of the drill.
- **Not verified:** a real receiver; the emails go to the local mailbox.

### 9. Payments of a popular product no longer restart each other

- **Problem:** every payment ended by writing `sold_count` on the product, so
  customers paying for the same product collided and MongoDB restarted whole
  payments: about two aborted transactions per successful one.
- **Change:** the payment only records its sale. A `sales_projection` worker
  adds the sales to `sold_count` every 5 seconds, one write per product
  (migration v32 indexes what waits). Checkouts of the same product now take
  turns inside an API process instead of colliding over its stock.
- **Result:** payment confirmation p95 about 2,440 → 51 ms, twice the paid
  orders, aborted transactions 15,492 → 80 (`docs/perf-log.md`). Checkout is
  slower in that one-product test, about 200 → 560 ms p95, because the
  customers now meet there.
- **Effect to know:** the popularity sort is a few seconds behind.
- **Also:** the integration tests' Redis moved to port 16380; 6380 is used by
  another local project.
- **Verified:** every paid unit counted under load (5,683 of 5,683); a test
  with four workers at once counts each sale once; 67 integration tests, unit
  tests, a race check of the turns, lint and the alert rules pass.
- **Not verified:** several API instances under this load.

### 10. Eighteen more Flutter lint rules on

- **Change:** the rules about leaks, stale state, nulls in text, dialogs using
  the wrong context and some shorthand are now enforced; 99 → 81 still off.
- **Bugs found and fixed:** an order with a tracking number but no carrier
  showed "null: TH123"; an order screen closed while loading started a refresh
  timer nobody stopped; opening a chat could use the list after it was gone;
  a request retried after signing out was sent as "Bearer null"; the client
  used for each token refresh was never closed.
- **Also:** failures that were skipped in silence (background refresh,
  settings, sign-out) now leave a line in the debug log.
- **Kept off on purpose:** `avoid_passing_async_when_sync_expected` (in tests
  two other rules ask for the opposite) and
  `avoid_top_level_members_in_tests` (one shared journey); their findings in
  the app itself are fixed.
- **Verified:** `dart analyze` clean, 541 tests and the customer journey. The
  "null:" fix has a check; the other bug fixes do not have one of their own.
- **Not verified:** native Android.

### 11. The Android journey no longer reads an old stock

- **Problem:** the frontend run of the last push failed on GitHub: "cancelling
  releases the reserved unit", expected 4, got 3. The API keeps public product
  answers for 5 seconds, and the test read the stock twice 3.3 seconds apart.
  The stock itself was released; the test depended on timing.
- **Change:** the journey's stock checks read past that cache.
- **Verified:** the log's times, the cache's key (the full address) and
  `dart analyze`.
- **Not verified:** the journey itself; it runs on GitHub with the next push.

## 2026-12-23 — Ten more tasks (after the push of `512d0e9`)

### 1. The backup check failed on GitHub

- **Problem:** "restored data: 20000 false 2": sales and stock differed after
  a restore.
- **Cause:** the test, not the backups. It stopped its shop with
  `pkill -f 'sales.insertOne'`, but mongosh renames its process, so nothing
  matched and the shop kept selling into the database being restored. The
  instructions already say to stop the API and worker before a restore.
- **Change:** the shop is stopped by its process id, and the test fails if
  sales still move. It also waits for the first sale instead of one second,
  and checks that the backup holds only part of the sales, which proves they
  overlapped.
- **Verified:** the old test failed 2 of 3 runs here with the same message;
  the new one passed 3 of 3 under the same load.
- **Not verified:** on GitHub, until the next push.

### 2. The Android journey could not open the keyboard on GitHub

- **Problem:** "Timed out waiting for native keyboard after 3 requests".
- **Cause:** the runner's own home screen froze during a slow boot (the log
  has `ANR in com.google.android.apps.nexuslauncher`). Android's "isn't
  responding" box then kept the window focus, and Android gives no keyboard
  to a window without focus. The app was fine.
- **Change:** `test-real-backend-android.sh` closes such a box before each
  part by stopping the frozen app, and turns later boxes off for the run
  (the setting is put back afterwards).
- **Verified:** on a local API 36 emulator, with an app frozen on purpose:
  the box had the focus, the script's function removed it. Then the whole
  journey passed there (English sign-in, Thai shopping at font scale 2.0),
  including the stock check of the previous list's 11 and the floating tab
  bar, which had no native run yet. The contract test covers both cases.
- **Not verified:** on GitHub, until the next push.

### 3. The ten Dependabot updates

- **Change:** eight applied here in one commit: Alpine 3.25; the Go, Angular
  and Flutter minor updates; nginx, Prometheus, Jaeger, Alertmanager and
  Mailpit; Grafana 13; the two GitHub actions. Dependabot closes its own pull
  requests once this is pushed.
- **Held, with a rule so they are not proposed again:** TypeScript 7 (the
  Angular build package does not accept it) and Go 1.27 for the image only
  (tests run on the Go version in `go.mod`, so the shipped program would come
  from an untested compiler; raise both together).
- **Also:** Dependabot now watches the compose files in `testdata/` too.
- **Verified:** Go unit and integration suites, 148 dashboard tests, build and
  browser tests, `dart analyze`, 541 Flutter tests and the journey, the
  monitoring, load-balancer and backup checks, and a real Grafana 13 that
  loaded the dashboard and its data sources. One integration run failed at
  startup while the Flutter tests ran beside it; alone, the suite passes.
- **Not verified:** the release workflow with the new upload action.

### 4. Six more Flutter lint rules on

- **Change:** 81 → 75 rules still off. Now enforced: no nested `? :`, no
  `.first`/`.single` on a list that may be empty, `copyWith` with every field
  (partial copies are named for what they change), no account data cached in a
  screen, no aliases, and `WidgetRef` only in widgets.
- **Bug found and fixed:** editing a product whose category is not one of the
  app's five switched it to "Electronics" without a word, and saving stored
  that. The form now keeps and shows the category. The API accepts any
  category, so this could happen to products made outside the app.
- **Also:** the profile screen keeps only what the customer changes while
  editing, instead of its own copy of the account.
- **Verified:** `dart analyze`, 543 Flutter tests (two new; the category one
  fails on the old code) and the customer journey.

### 5. Checkout on several API servers, and a faster queue

- **Measured:** three API servers on one database sell more than one, not
  less, although their checkouts of one product sometimes collide and retry.
  Stock was exact in every run. `load-test.ps1 -ApiInstances 3` repeats it.
- **Problem 1:** customers buying the same product waited for each other's
  disk writes (14 of the 16 ms of a commit).
- **Change:** the next customer goes on once the commit is applied; the answer
  to the customer still waits until a majority has stored the order. Checkout
  p95 1745 → 514 ms and 39% more orders on the same busy PC
  ([perf log](perf-log.md)).
- **Problem 2, found on the way:** all start-up migrations shared one
  30-second deadline. On a slow disk the servers gave up and exited, also the
  ones only waiting for their turn; a long index build on real data would
  have failed the same way at every restart.
- **Change:** ten minutes, and the migration lock is extended while the work
  runs (it lasted two minutes, after which a second server could join in).
- **Verified:** unit tests, the integration suite (with a new test of the
  lock), golangci-lint, and three servers starting together on an empty
  database.
- **Not verified:** a replica set with several members, where waiting for a
  majority includes the network.

### 6. Sales report that finishes, search measured

- **Problem:** with 200,000 orders the admin sales report took 2 s for 30 days
  and over 20 s for a year, where some requests failed at the 30-second limit.
- **Cause:** the returns-by-shop part looked up a return for every paid order,
  and the seven parts of the report ran one after the other.
- **Change:** it starts from the returns, which are few; the parts run at the
  same time (`inParallel`); top products are grouped once. Now 0.6 s and 2 s
  ([perf log](perf-log.md)). The numbers in the report stay the same.
- **Search:** no change. Two ideas for relevance search were measured and
  dropped because they did not help; usual searches take under 0.1 s uncached.
- **Also:** the transaction count that `load-test.ps1` prints (task 5) failed
  on a quoting mistake; fixed, and that command was tried on its own.
- **Verified:** unit tests, the integration suite (report totals, top lists
  and returns by shop), golangci-lint.
- **Not verified:** the whole `load-test.ps1` after the quoting fix; many
  administrators opening the report at once.

### 7. The iOS app gets a build on GitHub

- **Problem:** nobody had ever built the iOS app, and it could not have been
  built: it asked for iOS 13 while Firebase, Stripe and the photo picker need
  iOS 15.
- **Found on the way:** without camera and photo permission texts, iOS would
  have refused every photo (profile, reviews, products). The app also did not
  tell iOS that it speaks Thai.
- **Change:** iOS 15 is the minimum (the same as a new Flutter project); the
  permission texts exist in English and Thai; a new workflow, `ios.yml`,
  compiles the app without signing on a Mac and checks the result. It runs
  only when iOS files or packages change. Mac runners are free while this
  repository is public.
- **Test on every machine:** `ios_project_test.dart` fails when a plugin needs
  a newer iOS than the app, or a permission text is missing in a language. It
  fails on the old project.
- **Verified:** that test, `dart analyze`, the workflow file with actionlint,
  and the Xcode project with a parser.
- **Not verified:** the Mac build itself, which first runs after a push; the
  app on an iPhone. Push notifications on iOS also need an Apple developer
  account.

### 8. Sellers add many products from a file

- **Before:** one product at a time.
- **Now:** seller dashboard, "Add products from a file": get a template, fill
  it in with Excel or Google Sheets, choose the CSV. The app first shows what
  would be added and every cell that needs a fix, with its line number; then
  one button adds the good lines, all of them or none.
- **Made for real files:** Thai or English titles and categories, prices like
  1,290.50 (12,50 is refused, not read as 1250), semicolons and tabs, and the
  Thai encoding that Excel uses for plain CSV.
- **Safe to repeat:** a name the shop already has is refused, so sending the
  file again, or from two devices at once, adds nothing twice. Followers get
  one notification per file instead of up to 200.
- **Limits:** 200 products a file. Photos and options are added afterwards.
- **Verified:** Go unit tests, the integration suite (with two imports at the
  same moment), golangci-lint, `dart analyze`, all Flutter tests, and the page
  in the screenshot catalogue.
- **Not verified:** choosing a file with the real Android, iPhone or browser
  file picker.
- **New package:** `file_selector`, from the Flutter team.

### 9. Product suggestions

- **Product page:** "Often bought together" and "Similar products".
- **Home:** "Recommended for you", from what the customer viewed and
  wishlisted last. Hidden while searching or filtering, and for someone new.
- **Where it comes from:** our own paid orders, wishlists and views. No
  outside service, package or key.
- **Privacy:** a product counts as bought together only when at least two
  customers bought both, so nobody's basket can be read from it. When the real
  privacy policy is written, it should mention suggestions.
- **Correct by construction:** sold-out products and a seller's own are left
  out; prices follow running flash sales like everywhere else.
- **Speed:** two new indexes (migration v33); at most the last 1,000 orders of
  a product are read; the product page's part is cached.
- **Verified:** Go unit tests, the integration suite (two customers, one
  private basket, query plans without full scans), golangci-lint,
  `dart analyze`, all 552 Flutter tests and the customer journey.
- **Not verified:** how good the suggestions are with real customers; the
  speed with 200,000 orders.

### 10. Parcels that report themselves

- **Problem:** an order stayed "shipped" until its seller marked it delivered.
- **Change:** a worker asks the carrier about shipped parcels, shows each step
  in the customer's order progress, and marks the order delivered through the
  seller's own path (ledger and notification included).
- **Carrier:** only a built-in fake, "Demo Express", for development
  (`PARCEL_TRACKER=fake`; parcels arrive after 2 minutes). Production rejects
  it. A real carrier is one new adapter behind `ParcelTracker`.
- **Seller app:** followed carriers are offered in the shipping dialog. Any
  other carrier still works, marked delivered by hand.
- **Safe with several servers:** each parcel is claimed first; a silent
  carrier does not hold up the others. Migration v34.
- **Verified:** Go unit tests, the integration suite (two sets of workers, one
  delivery, one sale booked), golangci-lint, `dart analyze`, all 554 Flutter
  tests and the customer journey.
- **Not verified:** a real carrier; the native Android journey after tasks 3
  to 10. Return and exchange parcels are not followed.

## 2026-12-24 — Ten more tasks (after the push of `337ae82`)

### 2. Redis 8

- **Change:** Redis 7.4 to 8.12 in the multi-server setup, the integration
  tests and the chat load test. Nothing is stored in it that must survive:
  rate limits, chat streams and events only.
- **Verified:** the integration suite (shared limits, two servers) and the
  chat load test with 200 chats over two servers: every reply arrived, half
  within 47 ms and 95 % within 99 ms (limit 1 s).
- **Note:** Redis 8 can also be used under the AGPL; 7.4 could not.

### 1. After the last push

- **Checked:** the backend, app, monitoring and security runs on GitHub all
  passed on `337ae82`, including the Android journey there.
- **Change:** the iOS build only starts by hand now; iOS is on hold.
- **Local Android build:** failed at first with "cannot find symbol" for three
  Firebase plugins. The output of earlier package versions was still in
  `frontend/build/`; deleting `build/firebase_*` fixed it. No code was wrong.
  The result of the native run is under "Native Android" at the end of this
  list.

### 5. Sellers reply to reviews

- **Problem:** a shop could not answer a review in public.
- **Change:** one public reply per review, written, changed or removed by the
  shop in a new Reviews tab (waiting for a reply, or all). The product page
  shows it under the review, and the customer is notified of the first reply.
  A report of the review shows the reply too; admins can remove only the
  reply, in the app and in the dashboard. Migration v35.
- **Verified:** Go unit tests, the integration suite, `dart analyze`, 556
  Flutter tests, 148 dashboard tests with its checks and build.
- **Not verified:** a real push message on a phone.

### 6. Buy again

- **Change:** paid and closed orders have a "Buy again" button. It puts the
  products back into the cart at today's price and opens the cart. When
  something is sold out, no longer for sale or only partly in stock, the app
  lists it first.
- **Verified:** Go unit tests, the integration suite (raised price, deleted
  product, another person's order), golangci-lint, `dart analyze`, 559 Flutter
  tests and the deterministic journey.
- **Not verified:** the button on a real Android device or emulator.

### 7. Shops can go on holiday

- **Change:** a seller sets the day the shop takes orders again and an optional
  message (shop profile page). Until then the shop page, its product pages and
  the checkout say so, and nobody can order. Products can still go into the
  cart. The shop opens by itself on that day, or earlier by hand.
- **Correct by construction:** the check is part of the checkout transaction,
  so an order cannot slip through while the shop closes. Orders placed before
  can still be paid.
- **Verified:** Go unit tests, the integration suite (refused checkout, then
  the same checkout after opening), golangci-lint, `dart analyze`, all Flutter
  tests and the deterministic journey.
- **Not verified:** on a real Android device or emulator.

### 8. Search suggestions while typing

- **Change:** the catalog search completes what is typed with categories,
  products and shops, in Thai and English. An empty field offers the last 8
  searches, which stay on the phone and are forgotten at sign-out. The field
  also has a clear button. Migration v36 (an index on product names).
- **Speed:** the app asks only after a 300 ms pause; answers are cached and
  read names from an index.
- **Verified:** Go unit tests, the integration suite (Thai, brackets, query
  plans), golangci-lint, `dart analyze`, all Flutter tests and the
  deterministic journey.
- **Not verified:** on a real Android device or emulator, and with a large
  catalog.

### 9. Change prices and stock from a file

- **Change:** a seller downloads all products as a CSV file, edits the price
  and stock columns, and sees every change (old and new) before saving. Lines
  that need a fix are listed and left out. "Product files" in the seller
  dashboard opens this and the earlier "add products" page.
- **Correct by construction:** a stock number the seller did not touch never
  overwrites sales made in the meantime, and an edited one is refused when the
  stock moved since the download. Sending a file twice changes nothing twice.
- **Verified:** Go unit tests, the integration suite, golangci-lint,
  `dart analyze`, all Flutter tests, the deterministic journey and the
  screenshot catalogue's tool tests.
- **Not verified:** a round trip through real Excel or Google Sheets, and on
  a real Android device or emulator.

### 10. Order emails

- **Change:** customers get an email when an order is paid, shipped (with the
  parcel number), delivered or refunded. It is written in the language the
  order was placed in, or in both when an older app did not say. "Order
  emails" in the notification settings turns them off.
- **Safe by design:** the email waits in the same transaction as the order's
  change, and a worker sends it with retries, so a mail server outage never
  holds up a payment. Only verified addresses get one, and it never contains
  the delivery address. A crash right after sending can repeat an email.
- **Verified:** Go unit tests, the integration suite, golangci-lint,
  `dart analyze`, all Flutter tests and the deterministic journey. On the
  disposable stack, the paid, shipped and delivered emails of a real purchase
  arrived in Mailpit over SMTP, in Thai.
- **Not verified:** a real mail provider (including spam filtering), the
  refund email end to end (unit-tested only), and the Android app.

### 3. Privacy policy names suggestions, emails and chats

- **Problem:** the in-app policy did not say that products are suggested from
  what a customer viewed and saved, nor mention chats, returns, device
  identifiers, or the new order emails.
- **Change:** the English and Thai text say so, and where to turn emails and
  notifications off. The policy version is now 2026-12-24 in the API, the app
  and both load tests.
- **Effect:** existing customers are asked to accept the new version, and an
  app from before this change cannot register new accounts until it is
  updated.
- **Verified:** Go unit tests, the integration suite, `dart analyze` and the
  privacy-related Flutter tests.
- **Not verified:** the text is still a draft; the operator needs a legal
  review before release.

### 4. Next batch of Flutter lint rules

- **Change:** seven more `flutter_skill_lints` rules are on (75 off before, 68
  now): `avoid_constant_switches`, `avoid_ref_watch_outside_build`,
  `build_method_assigns_to_field`,
  `dialog_widget_subscribes_to_mutable_provider`, `prefer_single_setstate`,
  `prefer_type_over_var` and `records_map_return`. The code changed, no rule
  was silenced.
- **What it found:** the money-format helper hid subscriptions made inside
  nested builders. It is now the `moneyLocale` provider, watched at the top of
  each `build`. The address sheet at checkout gets the chosen address passed
  in instead of watching what it changes itself.
- **Left off on purpose:** `require_atomic_async_updates` and
  `network_http_call_in_widget_or_notifier` flag the normal
  loading-then-result pattern and calls that already go through a repository.
- **Verified:** `dart analyze` clean, all Flutter tests and the deterministic
  journey.

### Native Android

- After all ten tasks, English sign-in and the Thai shopping journey (text at
  200%, API 36 emulator, real API, MongoDB and Mailpit) passed, including the
  screen reader audit. An earlier run passed with only tasks 1, 2 and 5.
- The journey has no steps for buy again, the shop holiday, search
  suggestions, the price and stock file, seller replies or the order-email
  switch: it shows that the existing flows still work in a build that contains
  them. The new screens themselves have only widget tests.

## 2026-12-24 — Ten more tasks (after the push of `cb078f2`)

### 1. The security check passes again

- **Problem:** the secret scan on GitHub failed on `cb078f2`. It took a
  made-up idempotency key in a test (`integration-buy-again-0001`) for a real
  one. Nothing leaked, but the scan reads the whole history, so every later
  push would have failed too.
- **Change:** that exact text is excepted in `.gitleaks.toml`. A `pre-push`
  hook in `.githooks` runs the same scan on the commits about to be pushed;
  switch it on once per clone with `git config core.hooksPath .githooks`
  (done on this PC). Without Docker it says so and lets the push through.
- **Also fixed:** gitleaks answers "no leaks" when git fails and it has read
  nothing. The first version of the hook passed a bad range and let a fake
  token out in the test. The script now fails when the scanner logs an error.
- **Verified:** the full scan finds nothing now; in a throwaway clone a clean
  push went through, one with a fake GitHub token was stopped, and a range
  git cannot read fails.
- **Not verified:** on GitHub, until the next push.

### Found on the way: unknown URLs answered 200

- **Problem:** the new Android journey sent a request to a URL that does not
  exist and got `200 OK` with an empty body. The gzip middleware (since
  2026-12-16) started from status 200 and swallowed gin's own 404 text, which
  is written after the middlewares. It hit every client that accepts gzip, so
  the app and browsers; `curl` without it got the 404. Request logs and
  metrics counted these as 200 too.
- **Change:** the middleware starts from gin's status and hands its writer
  back when it is done.
- **Verified:** a test with and without gzip; it fails without the fix.

### 4. "Helpful" votes on reviews

- **Problem:** a product with many reviews shows only the newest; a customer
  cannot tell the shop or other shoppers which one helped.
- **Change:** signed-in customers mark a review as helpful and can take it
  back (`PUT`, `DELETE /reviews/{id}/helpful`). One vote per account, never on
  one's own review and never by the shop that sells the product (403
  `own_review_vote`). The count shows on the button and changes at once; a
  refused vote goes back and says why. "Newest" and "Most helpful" choose the
  order (`?sort=helpful`). Votes are part of the data export (format 12) and
  are deleted with the account or the review. Migration v38 gives existing
  reviews a count of 0.
- **Verified:** Go unit tests, golangci-lint (0 issues), the full integration
  suite with migration v38 (2026-12-25), `dart analyze`, 575 Flutter tests and
  the deterministic journey.

### 3. Four more Flutter lint rules

- **Problem:** 68 of the stricter rules were still switched off.
- **Change:** four are on, with their 50 findings fixed. HTTP status codes
  have one home (`HttpStatusCodes`). Texts that were glued together from parts
  are whole translatable messages, so Thai can order them its own way ("ส่วนลด
  10%", not "10% ส่วนลด"); coupon end dates in the seller dashboard now follow
  the app's language as well. Notifiers read their repository before they
  change state, and widgets no longer keep notifiers in variables.
- **Looked at and left off:** `build_calls_mutating_instance_method` flags the
  refresh timers lists start on purpose, `use_freezed_instead_of_immutable`
  would bring in another code generator.
- **Verified:** `dart analyze` clean, 575 Flutter tests and the deterministic
  journey.

### 5. Filter products by rating

- **Problem:** shoppers could filter by price and category but not by rating;
  "Top rated" only sorts.
- **Change:** a "4 stars and up" chip below the sort and price filters in the
  catalog and beside the filters in every shop. It works together with search,
  category, price and sorting, and starts again at page 1. The API takes
  `min_rating` (whole stars 1-5, else 400) for the catalog and for shops;
  products without a rating are left out.
- **Also fixed:** voucher cards on shop pages always said "off" in English.
- **Verified:** Go unit tests, golangci-lint (0 issues), `dart analyze`, 576
  Flutter tests and the deterministic journey.
  The full integration suite, with the new `TestCatalogRatingFilter`, passed
  on 2026-12-25, once Docker was back.

### 6. Save for later

- **Problem:** a customer who was not ready to buy something could only leave
  it in the cart or delete it.
- **Change:** a cart line can be saved for later and moved back. The saved list
  (50 lines at most) sits under the cart with today's price and stock; moving a
  line back takes as many units as are left and says so when it is fewer.
  Sold-out lines stay on the list. New endpoints: `POST /cart/save-for-later`,
  `POST /cart/move-to-cart`, `DELETE /cart/saved/{product_id}`. The cart and
  the saved list are now in the personal-data export (format 13), and account
  deletion erases them with the cart. No migration.
- **Also fixed:** a size or colour that sold out or was switched off while in
  someone's cart made `GET /cart` answer 404, so the whole cart would not open.
  Such a line now stays as it was. The tab strip on the seller and admin
  dashboards reported itself 10 px too short, which made the buttons above it
  smaller than the 48 px touch size.
- **Verified:** Go unit tests, golangci-lint (0 issues), the new integration
  test (`TestSaveForLater`), `dart analyze`, 579 Flutter tests and the
  deterministic journey.
- **Not verified:** on a native Android device.

### 2. Android steps for the new screens

- **Problem:** buy again, the shop holiday, search suggestions, replies to
  reviews and the order email switch had never run on a real Android system.
- **Change:** a second journey in the shopping test. The shop replies to a
  review and closes for a holiday; the customer finds the product through a
  suggestion, buys an old order again, is stopped at checkout by the holiday
  and switches the order emails off. Both journeys share their steps in
  `integration_test/support/`.
- **Verified:** on the Pixel 10 Pro XL emulator (API 36), in Thai at 200% text
  size against the disposable server; screenshots looked at.
- **Not verified:** together with the first journey in one run; that is the
  full native run at the end of this list.

### 7. Low-stock alerts for sellers

- **Problem:** a seller found out that a product had run out only by looking,
  or when customers asked for it.
- **Change:** each product in the seller dashboard can get a limit from 1 to
  9999 units. Within a minute of the stock being at or below it, the seller
  gets one notification (and a push, under "Stock alerts"); tapping it opens
  the product form. Sizes and colours count on their own. The same line is
  reported again only after it was above the limit in between. The app words
  the notice in its own language. New endpoints: `GET /seller/stock-alerts`,
  `PUT`, `DELETE /seller/products/{id}/stock-alert`; migration v39.
- **How:** a worker compares what is low with what it reported, because stock
  falls in many places. The limit is kept apart from the product, which is
  public and which checkouts write.
- **Verified:** Go unit tests, golangci-lint (0 issues), integration tests on
  MongoDB (a checkout, a refill and a second fall, variants, switching off),
  `dart analyze`, 582 Flutter tests and the deterministic journey.
- **Not verified:** a real push on a device.

### 8. Quick replies in chat

- **Problem:** shops type the same short answers again and again.
- **Change:** a shop saves up to 20 answers of at most 300 characters. In its
  chats a new button beside the message field lists them; one tap puts the
  answer into the message, after what is already written, and the seller still
  sends it. The same list adds, edits and deletes them. New endpoints:
  `GET`, `PUT /seller/quick-replies`. The answers are in the seller's data
  export (format 14).
- **Verified:** Go unit tests, golangci-lint (0 issues), a MongoDB integration
  test (own shop only, a refused list changes nothing, export),
  `dart analyze`, 585 Flutter tests and the deterministic journey.

### 9. Orders file and packing slips for sellers

- **Problem:** sellers could work with their orders only inside the app: no
  list for their bookkeeping and nothing to put into a parcel.
- **Change:** the orders tab of the seller dashboard downloads the orders of
  chosen days as a CSV file (the last 30 days by default, at most a year and
  5,000 orders), and each paid order has a packing slip: a PDF in English or
  Thai with the address, the products, their quantities and a box to tick,
  without prices. New endpoints: `GET /seller/orders/export`,
  `GET /seller/orders/{id}/packing-slip`.
- **How:** the file has one line per product; an order's amounts stand only on
  its first line, so a column adds up. Phone numbers get dashes and the
  carrier stands beside the tracking number, or a spreadsheet would change
  them. The slip is drawn with the receipt's fonts and layout.
- **Verified:** Go unit tests, golangci-lint (0 issues), a MongoDB integration
  test, slips with 2 and 40 products looked at in both languages,
  `dart analyze`, 588 Flutter tests and the deterministic journey.
- **Not verified:** opening the file in Excel, printing from a phone.

### 10. Signed-in devices

- **Problem:** customers could not see where their account was signed in, and
  a lost phone could only be shut out by changing the password.
- **Change:** Profile > Signed-in devices lists each device or browser with
  its name, when it signed in and when it was last used, this one first. One
  device or all the others can be signed out. New endpoints:
  `GET`, `DELETE /users/me/sessions` and `DELETE /users/me/sessions/{id}`.
- **How:** a session is one sign-in; its id, name and start pass from each
  refresh token to the next, and the access token names it. Signing out
  deletes the session's refresh tokens and push devices and remembers its id
  on the user, so its access token is refused at once instead of after 15
  minutes. The app sends the phone's model (`device_info_plus`); browsers are
  read from their user agent. No IP address is stored.
- **Privacy:** the policy says so and has a new version (2026-12-25), so
  customers are asked to read it again. The sessions are in the data export
  (format 15) and deleted with the account.
- **Found on the way:** a device that retried after being signed out in the
  middle of a renewal would have counted as a stolen token and signed every
  device out; covered by a test. The sign-out dialog did not fit a small phone
  at 200 % text; it scrolls now.
- **Verified:** Go unit tests, golangci-lint (0 issues), a MongoDB integration
  test (three sign-ins, one signed out, then the others), `dart analyze`,
  593 Flutter tests and the deterministic journey.
- **Not verified:** the device name on a real phone.

### Native Android, end of the list

- **Change:** the second journey also covers the newest screens: the shop sets
  a low-stock alert, takes a packing slip and answers a chat with a saved
  reply; the customer votes a review helpful, saves a cart line for later and
  back, and signs out the other device, whose token is refused at once.
- **Verified:** sign-in in English, then both journeys in one run, in Thai at
  200% text size, on the Pixel 10 Pro XL emulator (API 36) with a fresh
  disposable server; screenshots looked at. The full MongoDB, S3 mock and
  Redis integration suite passed as well (84 tests in `internal/app`, the
  external Stripe one skipped).
- **Found on the way:** mistakes in the test only. It tapped the "Orders"
  total on the seller dashboard instead of the tab, depending on the scroll
  position, and an aborted run left an unread chat that the next one counted:
  use a fresh database for each complete run.
- **Not verified:** a real phone, a real push, printing.

## Ninth list (2026-12-25)

Ten tasks, small to big, one commit each: review filters, order search, new
sign-in alerts, lint rules, splitting large files, hidden products, chat
photos, offline use, categories run by admins, shop staff.

### 1. Filter reviews by stars and photos

- **Problem:** a product's reviews could only be sorted. Someone looking for
  the 1-star reviews, or for photos, had to read them all.
- **Change:** `GET /products/{id}/reviews` takes `rating` (1-5) and `photos`
  (`true`), else 400; the page's `meta` follows the filter. The summary now
  counts the reviews per star and those with photos, always over all reviews.
  The app shows a chip for each number of stars somebody gave and one for
  photos, with counts; a filtered list shows up to 20 reviews instead of 5.
  The chips stay in place while the next choice loads.
- **Verified:** Go unit and architecture tests, golangci-lint (0 issues),
  the review and demo-store integration tests, `dart analyze`, 594 Flutter
  tests and the deterministic journey.
- **Not verified:** on a native Android device. Reviews after the first 20 of
  a choice are still not reachable in the app.

### 2. Search and filter "My orders"

- **Problem:** a customer could only scroll their orders, 20 at a time.
- **Change:** `GET /orders` takes `search` (up to 5 words; each must be in a
  product's name, the shop's name or the tracking number, or be the end of the
  order number the app shows, "#" allowed) and `status` (one or more, separated
  by commas), else 400. The screen has a search field that asks 350 ms after
  the last letter, and chips: All, To pay, To ship (paid and processing),
  Shipped, Delivered, Cancelled, Refunded. Search and chips scroll with the
  list, so they do not cover it on a small phone. No match says so and offers
  all orders again. The search reads only the customer's own orders, through
  the index the list already used (query plan test).
- **Verified:** Go unit tests, golangci-lint (0 issues), a new integration
  test (`TestOrderSearch`: Thai, order number, statuses, text like `.*`,
  another account), the query plan test, `dart analyze`, 595 Flutter tests and
  the deterministic journey.
- **Not verified:** on a native Android device.

### 3. Tell an account about a new sign-in

- **Problem:** the list of signed-in devices only helps somebody who looks at
  it. Nothing said that a new device had signed in.
- **Change:** the account remembers the names of the devices it signed in
  with (at most 20, on the user, in the data export as format 16, erased with
  the account). A password sign-in on another one writes a notification that
  opens the signed-in devices, and an email in English and Thai when the
  address is confirmed. The first device is no news, and accounts from before
  this change trust the devices they are signed in on. The email goes through
  the order email worker, so a mail outage delays it, and it has no off
  switch. A failed notice is logged and never keeps the user out.
- **Safety:** the device chooses its name, so messages keep only its letters,
  digits and simple marks: no link can be smuggled into our email.
- **Limits:** two phones of the same model count as one device. It is not
  pushed.
- **Verified:** Go unit tests, golangci-lint (0 issues), the whole
  integration suite (new: `TestNewSignInNotice`,
  `TestSignInNoticeForOlderAccounts`), `dart analyze`, the full Flutter tests
  and the deterministic journey.
- **Not verified:** a real mail provider; a native Android device.

### 4. Three more Flutter lint rules, one place for numbers and dates

- **Problem:** 25 places built their own money or date format. The shop page
  always wrote voucher amounts the Thai way and said "New" in English.
- **Change:** all formatting lives in `BahtFormatting` and
  `DateTimeFormatting` and takes the app's language; "New" is translated.
  `ad_hoc_intl_format`, `datetime_now_requires_timezone_intent` and
  `avoid_top_level_members_in_tests` are now enforced. The shared customer
  journey moved to `frontend/test/helpers/customer_journey.dart`.
- **Still off:** 61 rules, each with its count in
  `frontend/analysis_options.yaml`.
- **Verified:** `dart analyze`, the full Flutter tests (new:
  `number_and_date_format_test.dart`) and the deterministic journey.
- **Not verified:** a native Android device.

### 5. Split the two largest files

- **Problem:** `growth_usecase.go` (1,750 lines) held five unrelated use
  cases, and `product_detail_screen.dart` (1,432 lines) ten widgets.
- **Change:** no behaviour change. Backend: `engagement_usecase.go`,
  `coupon_usecase.go`, `coupon_quote_usecase.go`, `notification_usecase.go`,
  `support_usecase.go` and `refund_usecase.go`. App: the screen keeps its
  state (299 lines); body, gallery, purchase bar, seller card, reviews,
  restock alert and small controls are files in `product/presentation/widgets`.
- **Verified:** a line-by-line comparison shows the same code before and
  after, except imports and `@visibleForTesting`, which no longer fits
  widgets another file uses. Go unit and architecture tests, `dart analyze`,
  the full Flutter tests and the deterministic journey.
- **Not verified:** a native Android device.

### 6. Hide a product without deleting it

- **Problem:** the only way to take a product off the shop was to delete it,
  with its place in wishlists and its page.
- **Change:** a seller hides a product and shows it again from their product
  list. While hidden it is missing from the catalog, search, suggestions,
  recommendations, wishlists and flash sales; its page answers 404 and it
  cannot be bought, also from a cart it is already in. Orders placed before go
  on. Reviews, sales figures and the shop's rating stay. The seller keeps
  editing it (new `GET /seller/products/{id}`), editing does not show it
  again, and admins see "Hidden by the seller". Migration v40 adds a small
  index for hidden products.
- **Limits:** customers cannot open or write reviews of a hidden product. A
  cart line of a hidden product looks normal until checkout, as with a
  deleted one.
- **Verified:** Go unit and architecture tests, golangci-lint, integration
  tests (new: `TestHiddenProductLeavesTheShopButKeepsItsHistory`), `dart
  analyze`, the full Flutter tests, the deterministic journey, and the
  dashboard's checks, tests and build.
- **Not verified:** a native Android device.

### 7. Photos in chat

- **Problem:** a customer with a broken product could only describe it in words.
- **Change:** `POST /conversations/{id}/photos` sends one photo with an optional text, from either side. The app has a photo button in the chat, shows the photo before it is sent, and opens it full screen. Lists and notifications say "Sent a photo" when there is no text. A reported message shows its photo to the admins in the app and the dashboard; removing the message deletes the files, and so does deleting the account. Photos are in the personal data export (format 17).
- **Limits:** a photo's link works without signing in. The names are random, so nobody can guess one, but whoever has the link can open it. One photo per message; a new chat still starts with a text. If deleting a file fails, it is logged and the file stays.
- **Verified:** Go unit tests, golangci-lint (0 issues), the chat, review photo, export and deletion integration tests on MongoDB and the S3 mock, `dart analyze`, 604 Flutter tests and the journey, Angular checks with 148 tests and the build.
- **Not verified:** native Android with the real photo picker; the privacy policy text does not name chat photos yet (one policy update follows at the end of this list).

### 8. Use the app without internet

- **Problem:** without a connection the app showed errors only, and opening it without one signed the customer out.
- **Change:** the app keeps the last 60 answers for the catalog, product pages (with reviews and questions), orders and the own account in its cache folder, and shows them when the API cannot be reached. A bar on top says there is no connection and has a "Check again" button; the app also checks every 10 seconds, and reloads the shown pages once it is back. Add to cart, buy now, checkout and pay again are switched off meanwhile. Starting the app offline keeps the session. A session now ends only when the API refuses it, not when the API is unreachable or answers 5xx, also while renewing a token.
- **Limits:** only pages opened before are there, and pictures only if they were loaded before. The file is not encrypted; it lies in the app's private folder, is left out of backups, and is deleted at sign-out and sign-in. It holds the customer's orders with addresses, but no tokens, codes or payments. Nothing is kept in a browser. Changes made offline are not queued.
- **Verified:** `dart analyze`, 613 Flutter tests and the journey, with new tests for restart, sign-out, sign-in, the size limit, the bar and the buy buttons. The old test that expected a sign-out after a connection timeout was changed on purpose.
- **Not verified:** native Android in airplane mode.

### 9. Categories managed by admins

- **Problem:** the five product categories were fixed in the API and in the app; a new one or another name needed a release.
- **Change:** admins add, rename (English and Thai), reorder and remove categories in the dashboard's Products tab, and save the list as a whole (`PUT /admin/categories`, audited). The app reads it from `GET /categories` for the catalog chips, search, product form, product page and shop page, where the chips showed untranslated names before. Product files accept the names in both languages. Renaming touches no product: products store a code that never changes. A category in use cannot be removed, and an outdated list is refused, so two admins cannot undo each other.
- **Limits:** only in the web dashboard, not in the app's admin pages. The app shows a change after a restart or after pulling the catalog down. Searching by a new category name works through the suggestions, not in the full-text search, which knows the code. The product API still accepts any category text, as before.
- **Verified:** Go unit tests, golangci-lint (0 issues), integration tests on MongoDB (new: `TestAdminsManageProductCategories`), `dart analyze`, 616 Flutter tests and the journey, Angular checks with 150 tests and the build.
- **Not verified:** the dashboard's browser tests (they run at the end of this list) and native Android.

### 10. Staff accounts for shops

- **Problem:** a shop had one login. Anyone who helped had to share the owner's password and could then reach the payout account too, and nobody could tell who did what.
- **Change:** the owner invites an email address and chooses products and stock, orders and returns, or chats, questions and reviews. The person accepts in the app with their own account, once its email address is confirmed, and sees only the shop pages they may use. Payouts, sales figures, coupons, flash sales, the shop page and staff stay with the owner. The owner sees for 90 days what staff changed or downloaded, and can change permissions or remove someone; both count from the next request.
- **How:** `middleware.ShopAccess` runs a staff request as the shop, and only for the routes listed in `middleware.StaffRoutes`. A route that is not listed is closed to staff. Migration v41, export format 18. Deleting an account ends the work and takes the name out of the log.
- **Limits:** one shop per person, at most 20 staff per shop, never sellers or administrators. The invitation comes as an in-app notification, not by email, and only for an account with that confirmed address. Shop notifications (new order, chat, low stock) still go only to the owner. The customer sees the shop's name, not who wrote. Staff cannot report chat messages, and cannot use the Angular seller page.
- **Verified:** Go unit tests, golangci-lint (0 issues), integration tests on MongoDB (new: `TestShopStaffWorkWithinWhatTheOwnerAllows`, `TestRemovedShopStaffLoseAccessAtOnce`), `dart analyze`, 622 Flutter tests and the journey, the screen catalogue check.
- **Not verified:** native Android, and the push message for an invitation.

### Closing step: privacy policy and references

- **Change:** the privacy policy (EN and TH, version `2026-12-25.2`) now names the photos in chats, the notice about a new sign-in, the pages kept on the phone for reading offline, and what shop staff see and what their work leaves behind. Everyone is asked to accept it once. `docs/feature-map.md` names the files that replaced `growth_usecase.go`.
- **Verified:** the whole integration suite on MongoDB, S3 mock and Redis, Go unit tests, the dashboard's browser tests (10 passed, the real-backend one skipped as usual) and `dart analyze`.
- **Not verified:** the text is still a draft that the operator must have reviewed.

### Leaving a chat ends its live request

- **Change:** the app now closes a chat's live-updates request when the chat is left. Dio ends a streamed answer only through a cancel token, which was missing, so each chat left behind kept one of the account's five live requests for up to five minutes, and a lost connection raised an uncaught error.
- **Verified:** a new test against a local socket failed before the change (still open after 2 s) and passes now; the chat tests pass; found and confirmed on the Android emulator.
- **Not verified:** a release build on a real phone.

### Category names on product cards, and the note without a connection

- **Change:** product cards show a category's current name in the app's language instead of its code, and a long name gives way to the sale badge. With large text the "no connection" note uses the whole width, with its button below. "Buy again" is off without a connection, like the other buying buttons.
- **Verified:** new widget tests for the card and the note, 626 Flutter tests, the customer journey, `dart analyze`, and the Android run below.
- **Not verified:** a release build on a real phone.

### Android steps for the newest features

- **Change:** a third native journey covers the staff invitation and log, the new sign-in notice, admin categories, the review and order filters, chat photos, hiding a product, and reading in airplane mode, which the runner script switches when the journey asks. Details in `docs/android-shopping-verification.md`.
- **Verified:** `scripts/test-real-backend-android.sh` passed on the local emulator (API 36, Thai at font scale 2.0) with all journeys and the screen-reader check; the script's contract test covers the airplane-mode requests.
- **Not verified:** the airplane-mode step on the CI emulator (API 35), and real push delivery.

## 2026-12-26: Note to the shop at checkout

- **Done:** customers can write an optional note (300 characters) to each shop when they check out or buy now. The shop sees it on the order card, the packing slip (above the products) and in the order file (new last column); the customer sees it on the order. Deleting the account removes it.
- **Contract:** `notes` per `seller_id` in `POST /cart/checkout`, `note` in `POST /cart/buy-now`, `customer_note` on orders, 400 `invalid_order_note`. The note is part of what an `Idempotency-Key` stands for.
- **Verified:** Go unit tests, the order file integration test (cart, buy now, too long, CSV formula guard), `dart analyze`, all Flutter tests.
- **Not verified:** on a native Android device (planned for the end of this list).

## 2026-12-26: Review reminders

- **Done:** three days after a delivery the customer gets one notification asking for a review, naming the products of the order they have not reviewed yet. None after a refund, for products no longer sold, or when the new "Review reminders" switch is off. Tapping it opens the product.
- **How:** a delivery marks the order as waiting; a worker decides each order once (`REVIEW_REMINDER_DELAY_MINUTES`, migration v42). Orders delivered before this change are never reminded about, so nobody gets a flood.
- **Contract:** `review_reminders` in the notification preferences (default on, optional in the PUT); notification type `review_reminder`; export format 19.
- **Verified:** Go unit tests, an integration test through the API and the worker, `dart analyze`, all Flutter tests.
- **Not verified:** a real push on a phone; native Android (planned for the end of this list).

## 2026-12-26: Three more Flutter lint rules

- **Done:** three more `flutter_skill_lints` rules are on (57 are still off): helper methods that return widgets became real widget classes (address form, emailed codes, product image, returns, the admin lists), record fields are read by name instead of by number, and state set after a wait is checked to still be in use.
- **Behaviour:** when the app tries a second API address, requests sent meanwhile keep the first address until the second has answered. Nothing else changes for users.
- **Verified:** `dart analyze` without findings, a new test for the admin lists, all Flutter tests and the customer journey.
- **Not verified:** native Android (planned for the end of this list).

## 2026-12-26: A cart that loses nothing, and opens faster

- **Found:** two changes at the same moment undid each other, because each stored its whole copy of the cart, and so did reading it. In a test, 7 of 8 products added at once disappeared. The first two requests of a new customer could also answer 500.
- **Fixed:** the cart has a version number. A write from an older copy is refused and starts over on the newest cart; reading stores nothing. A cart that keeps changing answers 409 after 12 tries.
- **Faster:** the products of all lines are read in one query instead of two per line. On this computer, a cart with 30 lines opens in 4 ms instead of 78 to 125 ms, and its delivery quote takes 5 ms instead of 76 to 169 ms (middle value of 40 requests, two rounds).
- **Verified:** unit tests, integration tests with 8 products added while the cart is read (existing cart, first cart) and during a checkout, the full integration suite, golangci-lint without findings.
- **Not verified:** under load on several servers.

## 2026-12-26: Two long files split

- **Done:** the seller dashboard screen (1,192 lines) keeps only the page and its tabs (154); each tab has its own file in `seller/presentation/widgets`. `cart_usecase.go` (1,086 lines) keeps reading and changing the cart (145); checkout, lines and prices, coupons, delivery and fingerprints moved to `cart_checkout.go`, `cart_lines.go`, `cart_coupons.go`, `cart_shipping.go` and `checkout_fingerprint.go`.
- **Behaviour:** unchanged. The lines before and after were compared: only imports differ.
- **Verified:** Go unit and architecture tests, `dart analyze`, all Flutter tests and the customer journey.

## 2026-12-26: Change the email address

- **Done:** customers, sellers and admins can move their account to another address: password first, then a 6-digit code mailed to the new address. The old address gets a warning (if it was verified) and the app shows a notice.
- **How:** the account keeps its address until the code comes back; pending reset and verification codes stop working then. The warning goes out through the existing email worker, so a mail server that is down does not lose it. The field is called `new_email`, so the limit counts per account and not per typed address.
- **Verified:** unit tests, an integration test of the whole change (wrong password, taken address, wrong and used code, sign-in with the old and the new address), golangci-lint (0 issues), `dart analyze`, 633 Flutter tests and the customer journey.
- **Not verified:** delivery through a real mail server; the screen on an Android device (planned at the end of this list).

## 2026-12-26: A photo for each variant

- **Done:** a seller chooses which of the product's photos shows a variant. The product page turns to it when the variant is chosen, the option shows it as a small picture, and the cart, checkout and order use it.
- **How:** the variant stores the reference of one of the product's own photos (`image`), never another address. An app that does not know the field keeps the photo when it saves; removing the photo from the product takes it off the variant.
- **Also fixed:** the buy-now checkout showed the regular price on the product line during a flash sale (its total too: see "Buy now during a flash sale").
- **Verified:** unit tests, an integration test from the product to the order, `dart analyze`, all Flutter tests and the customer journey.
- **Not verified:** the screens on an Android device (planned at the end of this list).

## 2026-12-26: Products that go on sale at a set time

- **Done:** a seller plans when a new product goes on sale (up to 90 days ahead), or plans the return of a hidden one. Until then shoppers cannot find or buy it; at that time it appears and the shop's followers are told. Showing it early tells them then.
- **How:** a planned product is a hidden product with `publish_at`, so every rule about hidden products already applies. A worker (same interval as the back-in-stock alerts, one minute by default) shows it and queues the news in one transaction. Migration v43.
- **Also fixed:** queuing the same news twice inside a transaction would have ended that transaction; the outbox now skips an existing entry instead of running into it.
- **Verified:** unit tests, an integration test (past time refused, hidden until its time, followers told once, shown early, planned again, plan dropped), golangci-lint (0 issues), `dart analyze`, 638 Flutter tests and the customer journey.
- **Not verified:** the pickers on an Android device (planned at the end of this list).

## 2026-12-26: Buy now during a flash sale

- **Problem:** the buy-now checkout added up the regular price during a flash sale. The customer saw a total that was too high (the API charged the sale price), and a voucher never counted: the app compared the quote with its own total and dropped it, so the order went out without the voucher.
- **Fix:** the checkout uses the price now, like the product page. The entry about variant photos had said the total was right; it is corrected.
- **Verified:** a new widget test (200.00 instead of 240.00) and the other checkout tests, `dart analyze`.

## 2026-12-26: The API description parses again

- **Problem:** the cart commit of today put a line in the middle of an answer in `openapi.yaml`, so the file was no longer valid YAML. Nothing read the file, so no test noticed.
- **Fix:** the line is in its place, and `backend/api/openapi_test.go` now checks that the file parses, that every reference leads somewhere and that no operation id is used twice.
- **Verified:** the new test fails on the old file and passes on the repaired one.

## 2026-12-26: Voucher wallet

- **Done:** customers save a shop's vouchers on the shop's page and find them under Account, "My vouchers": the ones to use first on top, the ones that end within three days marked, and used, withdrawn or expired ones named as such. Rewards for following a shop are listed too. Checkout names the saved voucher that takes the most off and applies it with one tap.
- **How:** collection `coupon_wallet` (migration v44; entries go by themselves 30 days after the voucher's end), at most 50 per customer. The suggestion uses the rules of the quote, which were split into small functions for it, and reads all vouchers and their use in a few queries. Applying still goes through the quote and checkout. Saved vouchers are in the data export (format 19) and are erased with the account. The demo store's customer has one saved.
- **Verified:** Go unit tests, a MongoDB test (save twice, suggestion, use, export, remove), golangci-lint (0 issues), all Flutter tests and the customer journey, `dart analyze`, the screens catalogue's tests.
- **Not verified:** on a native Android device.

## 2026-12-26: Thai search forgives typos and word order

- **Done:** a Thai search that finds nothing is matched against the names in the catalog. "เสื้อยึด" finds "เสื้อยืด", and "ผ้าฝ้ายสีขาว" finds "เสื้อยืดสีขาว ผ้าฝ้าย". The app says which search it shows, as it already did for English.
- **How:** no Thai word list: the shop's own names say what the words are, which also covers brands and needs no licence. The search is laid over each name letter by letter; it may differ in one letter (two from ten letters on) and be split in up to four parts (`thai_search.go`). Names without the letters are skipped at once.
- **Also fixed:** page 2 of a corrected search was empty, for English too. Names of hidden products are no longer used for corrections.
- **Measured** (20,000 products, one computer): a search with results 82 ms before, 84 ms after; a corrected one about 180 ms, because it searches twice; one without results about 70-107 ms before, 92-100 ms after. The matching itself takes up to 2.5 ms for 5,000 names (30-50 ms in the first version).
- **Verified:** Go unit tests and a benchmark, MongoDB tests (typo, order, second page, hidden product), golangci-lint (0 issues).
- **Limits:** only product names and categories correct a search, not descriptions, and only of the 5,000 products that are read for it. A Thai search that finds something is never widened.

## 2026-12-26: Privacy policy names the new features

- **Change:** the privacy policy (EN and TH, version `2026-12-26`) now names the note to a shop, saved vouchers and the one suggested at checkout, the reminder to review a delivery and how to turn it off, and the messages about a changed email address. Everyone is asked to accept it once.
- **Verified:** Go unit tests, the app's privacy and registration tests, `dart analyze`.
- **Not verified:** the text is still a draft that the operator must have reviewed.

## 2026-12-26: Voucher codes on the shop page are shown whole

- **Change:** the save button took room from the voucher's code, so at 200% text the end of the code was cut off (seen in the Android screenshots). The button now sits beside the discount, the card grows with the text up to the screen's width, and a long code takes a second line.
- **Verified:** a widget test with a 24-character code at text scales 1.0 and 2.0, which fails without the change; 648 Flutter tests and the journey; `dart analyze`.
- **Not verified:** codes of 25 to 32 characters (32 is the longest the API accepts).

## 2026-12-26: Android steps for this list's features

- **Change:** a new native journey plans a product and shows it, finds one with a misspelled Thai search, checks a variant's photo, saves a voucher and uses it at checkout with a note to the shop, reads the review reminder and moves the account to another email address.
- **Verified:** the complete native Android run (API 36, Thai at font scale 2.0, fresh test stack): sign-in and all five shopping journeys. Also with this list's features in place: the complete MongoDB, S3 and Redis integration suite, Go unit tests, golangci-lint with 0 issues, 648 Flutter tests and the customer journey, 150 dashboard tests with the build, and 10 dashboard browser tests (1 skipped: the opt-in one against a real backend).
- **Not verified:** a planned product going on sale by itself on a device (covered by an integration test), CI, iOS, real email delivery and real push.

## 2026-12-26: Answer sizes and page speed are measured

- **Change:** an integration test measures what every page's main request answers and fails when one outgrows its limit, so CI notices a payload that grows. An opt-in Android test (profile build) measures the app's start, the photos in memory, slow frames while scrolling and the product page. The numbers before this list's changes are in the performance log.
- **Verified:** the size test against MongoDB; three Android runs of the unchanged app.
- **Not verified:** a real phone; start times on the emulator vary between runs.

## 2026-12-26: Product photos sized for where they show

- **Change:** product cards and shop logos load the 400 px copy of a photo instead of the full 1,600 px one, which cost about 10 MB of memory per card. The product page decodes its photos no wider than the screen and shows the card's copy until they arrive; only the photo viewer, which zooms, keeps every pixel.
- **Verified:** widget test of the three sizes, `dart analyze`, all Flutter tests and the customer journey.
- **Not verified:** the new numbers on Android come with this list's last entry.

## 2026-12-26: The app starts without the cart and the notifications

- **Change:** `GET /users/me/badges` answers the two numbers on the tab bar (80 bytes). The app used to load the whole cart and a page of notifications for them at every start; both now load when their tab opens, and tell the tab bar their number from then on. Adding a product to a cart that was never opened keeps the newer answer. Analytics starts after the first frame.
- **Verified:** integration test (a product in two variants counts once, reading all, 401 without a session), the size limit, the API description's test, five new Flutter tests, `dart analyze`, all Flutter tests and the customer journey.
- **Not verified:** the Android start with this change comes with this list's last entry; analytics needs a Firebase project.

## 2026-12-26: The admin dashboard loads a tab when it opens

- **Change:** the admin and seller dashboards and each admin tab are files of their own that load when they open, so signing in loads 281 KB of code and styles instead of 455 KB (74 KB instead of about 103 KB compressed). Opening the dashboard asks for the figures, users and products only (3 requests instead of 9); orders, and the operations lists, are asked for when their tab first opens and refresh with the dashboard from then on. The Operations tab's number comes from the figures: open tickets and pending refunds.
- **Verified:** 151 dashboard tests, type and architecture checks, the production build.
- **Not verified:** the browser tests run with this list's last checks.

## 2026-12-26: Product lists send only what a card shows

- **Change:** the catalog, search, shop pages, wishlist, recently viewed, similar and suggested products and flash sales answer `?view=card` with cards: name, shop, price, sale, stock, rating and the first photo, in the fields a product always had. Descriptions, further photos and variants stay with the product page. The app asks for cards; without the parameter the answers are unchanged for older apps. Twenty products shrink from 54.3 KB to 6.7 KB (17.7 KB to 1.0 KB compressed), a wishlist of 15 from 40.6 KB to 4.9 KB.
- **Verified:** Go unit tests of both views, the size limits against MongoDB, the API description's test, `dart analyze`, the affected Flutter tests.
- **Not verified:** all Flutter tests run again with the next entries.

## 2026-12-26: The app opens with what it showed last, and skips unchanged answers

- **Change:** at the start the last known account and catalog show at once while the new ones load; a refused session still ends, and an unreachable API no longer signs a known account out of view. The kept pages remember the version the API gave them, so an answer that has not changed is confirmed with a 304 and no body. The three values that restore a session are read together.
- **Verified:** Flutter tests of the 304 path, the restored account (corrected, kept while the API is down, dropped once refused) and the catalog's kept answer; `dart analyze`; all 657 Flutter tests and the customer journey, which also cover the small product cards.
- **Not verified:** on the web the browser does this itself, so the app sends no version there; start times on Android come with this list's last entry.

## 2026-12-26: Refresh only what somebody can see

- **Change:** the timers behind My orders, an open order and the refunds page wait while the app is in the background or their page is not on screen, and run on return. My orders re-reads its pages only up to the last order that can still change, every 12 seconds for an unpaid order and 30 for a parcel (an open order: 5 and 30). An open chat ends its live stream in the background, so it no longer marks messages read that nobody saw, and catches up on return; the badges reload on return too.
- **Verified:** Flutter tests of the pause in the background and off screen, the refresh on return and the pages a refresh reads; `dart analyze`; all Flutter tests and the customer journey.
- **Not verified:** battery use on a phone was not measured.

## 2026-12-26: Smaller order lists, and orders that did not change are not sent again

- **Change:** `GET /orders?view=card` leaves out the address, coupons and parcel steps, and the app's order list asks for it; clients that send nothing get the full orders as before. `GET /orders` and `GET /orders/{id}` carry an ETag and answer 304 when nothing changed; nothing of an account is kept on the server. Ten orders went from 12,943 to 5,483 bytes (1,540 to 924 compressed). The wishlist was already small through the product cards.
- **Verified:** integration tests against MongoDB for the size limits, the 304, another account sending the same ETag, and the new answer after a status change; Go unit tests, `go vet`, golangci-lint (0 issues) and the OpenAPI check; all Flutter tests.
- **Not verified:** the shop's order list stays full, since its cards show the address and note.

## 2026-12-26: The product page opens with its card and loads sections when reached

- **Change:** a tapped product card hands its photo, name and price to the product page, which shows them while the product loads; buying waits for the loaded product. On phones the shop, description, reviews, questions and related products load when the reader gets near them, once. Wide windows still load all of them.
- **Verified:** Flutter tests of the preview, of never showing another product's card, and of the reviews loading once on reaching them; all Flutter tests and the customer journey.
- **Not verified:** times on Android come with this list's last entry.

## 2026-12-26: Screens rebuild only the part that changed

- **Change:** the home screen's chips, suggestions and results are widgets of their own, so a new answer no longer builds the search panel and app bar. The app's admin dashboard keeps its frame when a list changes and loads accounts, products and orders when their tab opens, instead of all three at once. Sign-in, registration, account, checkout and the shop dashboard listen only to the value they show.
- **Verified:** a Flutter test that opening the admin dashboard reads one list; `dart analyze`; all Flutter tests and the customer journey.
- **Not verified:** the number of rebuilds was not counted on a device.

## 2026-12-26: No tab bar counts after signing out

- **Change:** the tab bar asked for its counts once more right after a sign-out and got a 401; it now asks only while somebody is signed in. The Android journey scrolls back up to the shop section, which the product page builds only near the screen.
- **Verified:** a Flutter test over sign-out and the next sign-in; the tab bar and architecture tests; `dart analyze`; the complete native Android run (API 36, Thai at font scale 2.0, mock payments), which covers this list's app changes: English sign-in and all five shopping tests.
- **Not verified:** the full Flutter suite was not repeated after this small fix.

## 2026-12-26: Keep connections open while a page is read

- **Change:** the app keeps idle API connections for 30 seconds instead of Dio's 3, so opening the next page no longer waits for a new connection. The page-speed test also times the first content of the product page. The "after" numbers of this list are in `docs/perf-log.md`.
- **Verified:** measured on Android (API 36 emulator, profile build, three runs): a product page is ready to buy in 126-145 ms instead of 819-911 ms; `dart analyze`; all 664 Flutter tests and the customer journey, which passed before a last rename in the connection code, and the affected tests after it; the web release build; the complete native Android run, including the airplane-mode step.
- **Not verified:** a phone on a real mobile network, where a new connection costs less than on this emulator.

## 2026-12-27: Repeat a read once when its connection was dead

- **Change:** the app keeps connections for 30 seconds, so one can die unnoticed when the phone changes networks. A read whose connection broke is now repeated once on a new one. Orders, payments and every other write are never repeated this way, because they may have arrived.
- **Verified:** Flutter tests against a local server that breaks connections: a read is repeated, only once, and a write never; the offline and connection tests; `dart analyze`.
- **Not verified:** a real phone changing networks. The full app tests run at the end of this list.

## 2026-12-27: Smaller order lists for shops and admins

- **Change:** `view=card` now also works on `GET /seller/orders` and `GET /admin/orders`, and the app's shop and admin lists ask for it. Admin cards add the customer's name; shop cards also the address, recipient, phone and note their page shows. Ten orders went from 12,941 to 6,741 bytes for a shop and 5,804 for an admin. Requests without it get full orders as before.
- **Verified:** a unit test that each reader's card holds only the personal data meant for them; the size limits against MongoDB; the OpenAPI check, handler tests and `go vet`; the app's admin and seller tests; `dart analyze`.
- **Not verified:** the Angular dashboard is unchanged, since its order list was already a small one of its own.

## 2026-12-27: Providers check that they still exist after waiting

- **Change:** the lint rule `use_ref_mounted_after_await` is on; its 72 findings in 18 files are fixed. After waiting for an answer, a provider whose page was closed stops instead of failing. What must still happen does: a confirmed payment, clearing the paid cart, unregistering the push device, and reporting which orders a failed payment left behind. This also fixed a bug: after a shop was loaded again (for example after following it on its own page), the follow button on a product kept waiting although the server had answered.
- **Verified:** a Flutter test of following after a reload, which fails without the fix; `dart analyze` with the rule on; all 668 Flutter tests and the customer journey, which also cover the two entries before.
- **Not verified:** native Android; it runs at the end of this list.

## 2026-12-27: Another delivery address for an order

- **Change:** a customer can send an order to another entry of their address book while it waits for payment or is paid (`PUT /orders/{id}/shipping-address`, a button on the order page). Once the shop starts packing, the answer is 409 `address_change_closed` and the button goes away. Fees and total stay the same. If the order was already paid, the shop gets one notification with the order number; the address itself is not in it, because push messages show on locked phones. Choosing the same address again changes nothing and tells nobody. The checkout's address sheet is now shared with the order page. This commit also carries the regenerated provider code that belongs to the entry before.
- **Verified:** an integration test with MongoDB (another person's order, an unknown address, the same request twice, a shop that already packs); all Go unit tests, vet and golangci-lint; Flutter tests of the change in Thai at 200% text, of the refusal, and of the shop's notice; `dart analyze`; all 671 Flutter tests and the customer journey.
- **Not verified:** native Android; it runs at the end of this list.

## 2026-12-27: Photos on returns

- **Change:** a customer can add up to three photos of what is wrong to a return, until the shop decides (`POST /returns/{id}/photos`). After asking for a return the app opens the list where the button is. The customer, the shop and the admins (Angular Operations tab and the app's admin Returns tab) see them; anyone else gets 404. The files have random names like chat photos, and both now share one way of storing and deleting them. They are in the data export (format 20) and are deleted with the account. The privacy policy names them, so its version is now 2026-12-27.
- **Verified:** an integration test with MongoDB and the S3 mock (another customer and the shop refused, three photos, the fourth refused, shop, admin and export see them, no more after cancelling, files gone with the account); Go unit tests, vet and golangci-lint; 151 dashboard tests, type and architecture checks, build; 673 Flutter tests, the journey and `dart analyze`.
- **Not verified:** native Android, where the photo picker is the phone's own; it runs at the end of this list.

## 2026-12-27: Photos in support requests

- **Change:** a customer can send a photo in a support request (`POST /support/tickets/{id}/photos`, a button beside Reply); the app shows it once more before sending. Admins see it in the Angular support panel and in the app's Support tab. A closed request takes no more. The files are private like those of chats and returns, and are in the data export. **Also fixed:** deleting an account left the customer's support messages in the database, although the app says only orders and reviews are kept. They, and their photos, are now deleted, and the deletion page names them. Requests of accounts deleted before today are not cleaned up.
- **Verified:** an integration test with MongoDB and the S3 mock (someone else refused, admin and export see the photo, closed request refused, request and file gone with the account); Go unit tests, vet and golangci-lint; 152 dashboard tests, type and architecture checks, build; Flutter tests in Thai at 200% text; all 675 Flutter tests, the journey and `dart analyze`.
- **Not verified:** native Android; it runs at the end of this list.

## 2026-12-27: Compare products

- **Change:** a signed-in customer can choose up to four products with Compare on the product page and see them beside each other (`/compare`): photo, price (a range when options differ), rating, stock, options on sale, category and shop. Products can be taken out one by one or all at once, and tapping one opens it. The choice stays on the device while the app runs and is forgotten at sign-out; the server was not changed. The page has an entry in the screen catalogue.
- **Verified:** Flutter tests of the table (options off sale, a product that cannot be loaded), of the limit of four, and of Thai at 200% text; all 678 Flutter tests, the journey, `dart analyze` and the catalogue tool tests. A first full run was stopped: the computer ran out of memory because of other programs, and the test engine crashed.
- **Not verified:** native Android (runs at the end of this list); the catalogue's picture was not taken.

## 2026-12-27: Ship many orders at once

- **Change:** a shop (or its staff with the orders permission) can ship up to 200 orders in one go on a new page, `/seller/ship-orders`, opened from the Orders tab. Either type one carrier and the tracking numbers, or download the waiting orders as a CSV, fill it in and choose it. The app first shows which orders are ready and every problem (unknown order, not waiting for a parcel, listed twice, missing or too long text, a number a spreadsheet rounded); only then does Ship change anything. New endpoints: `GET /seller/orders/to-ship`, `GET /seller/orders/ship-file`, `POST /seller/orders/ship`. Each order takes the same steps as when shipped alone. The app's two messages about unusable files no longer name products.
- **Verified:** Go unit tests, golangci-lint (0 issues) and integration tests (dry run changes nothing, unpaid and foreign orders refused, a second send ships nothing); all 681 Flutter tests, the journey, `dart analyze`, the catalogue tool tests.
- **Not verified:** a full list of 200 orders was not timed; the request may take up to 30 seconds. If it stops halfway, the orders already shipped stay shipped, and sending the list again ships only the rest. Native Android runs at the end of this list.

## 2026-12-27: Quantity discounts

- **Change:** a shop can give a discount to customers who buy several units of one product and option ("buy 3, save 10%"), set from its product list. The product page shows the offer and the price per unit; cart, checkout, vouchers, order and receipt all use the reduced unit price, and cart and receipt name the discount. Each option counts on its own, and a flash sale replaces the discount while it runs. New endpoint: `PUT`/`DELETE /seller/products/{id}/quantity-discount` (also for staff with the products permission).
- **Verified:** Go unit tests (rounding, options, flash sale first), golangci-lint (0 issues), integration tests of cart, checkout, buy now, flash sale and an edit by an app that does not know the discount, plus the existing price-related ones (coupons, flash sales, checkout, returns); all 685 Flutter tests, the journey and `dart analyze`.
- **Not verified:** native Android runs at the end of this list. A customer who returns part of a discounted purchase keeps the reduced price for the rest. While a cart quantity is being saved, the total shows the earlier unit price for a moment.

## 2026-12-27: Shops send news to their followers

- Change: a shop's owner sends followers a message of 5-300 characters with an
  optional product, at most 2 in 7 days (removed ones count). It shows on the
  shop's page and reaches followers as a notification, unless they switched
  "News from shops" off. Customers report it; the shop or an admin removes it,
  also from the followers' notifications. Migration v45, export format 21,
  privacy policy text. The export's format number in `openapi.yaml` was still
  19 and is now right.
- Verified: Go unit tests, vet, golangci-lint (0 issues), the full
  integration suite with a new
  test from sending to removal, 690 Flutter tests and the customer journey,
  `dart analyze`, 152 dashboard tests and its type check.
- Not verified: a real push on a device, delivery to a very large number of
  followers.

## Documentation review

**2026-12-24 · main at f11799f · local documentation only**

Added the [two-shop purchase walkthrough](concepts.md), 110 new concept
guides in 13 groups, and five original SVG illustrations. Updated the
[README](../README.md), [source map](feature-map.md) and
[project overview](project-overview.md) for 18 Flutter feature roots,
nine-tab seller and admin screens, process roles, provider recovery, migration
history through v38, and manifest and lockfile versions. The walkthrough
uses a fictional order. Its full sequence was traced in source, not exercised
as a single live purchase.

### Documentation evidence

- Reviewed the 43 reference groups against the repository inventory. The
  implementation uses Gin and Go interfaces, MongoDB transactions, Riverpod,
  Angular signals, MongoDB-backed jobs and optional Redis. Wallet-specific
  transfers, Spring/JPA, NgRx, PostgreSQL WAL, Debezium and Kafka were
  excluded. Existing operations, mobile and deployment guides remain in place.
- Both guide tables list the same 110 pages in order. Checked both directions
  of the navigation chain, return links, heading anchors and path case. All
  220 excerpts matched their source ranges after common indentation and
  line-ending normalization. Rendered 113 Mermaid diagrams in Chromium
  with Mermaid 11.17.2, parsed the five SVGs and inspected their layout.
- Compared 189 versioned method/path pairs in Gin with 189 OpenAPI operations,
  normalizing path-parameter names. Resolved 825 internal schema and parameter
  references. This checks route inventory and reference resolution only.
  It does not establish full response-schema conformance.

### Local verification

| Area | Observed result | Boundary |
| --- | --- | --- |
| Go | Uncached unit suite, vet, build and golangci-lint passed with zero lint issues. | Separate from tagged tests and CI race detection. |
| Disposable integration | Docker recovered after an initial startup failure. The MongoDB, S3 mock and Redis runner passed. Of 78 internal/app tests, 77 passed including TestCatalogRatingFilter. The external Stripe test skipped. | Supersedes the pending rating check above. No live payment, email or device push was sent. |
| Flutter | 576 tests passed with three skips in the non-integration run. The deterministic shopping journey passed separately. | dart analyze reported one informational filename diagnostic in the pre-existing untracked integration_test/extras_only.dart. Native Android and iOS were not rerun. |
| Angular | Architecture and type checks, 50 contrast pairs, six tooling tests, 148 unit tests and production build passed. Coverage was 91.75% statements, 91.67% branches, 86.34% functions and 91.63% lines. | Initial bundle 449.13 kB. No deployment. |
| Chromium | Ten smoke tests passed. The opt-in test skipped there and passed separately against the disposable API, including persisted ban state. | Port 18025 was occupied. An in-memory Compose override used loopback ports 28025 and 28080 for Mailpit and API. Test containers were removed. |
| Operations | Parsed 32 YAML files. Validated Compose models for base, profiles, scale, debug, integration and E2E. Monitoring checks passed for Prometheus rules, Loki, Alloy, Alertmanager, 18 alert sections and 33 dashboard panels. The isolated nginx failure checks passed. | No live alert delivery, recovery drill, destructive restore, load test, remote CI or release operation. |

### Findings for separate review

- The Angular login form initializes both demo sign-in fields in source.
  No values are reproduced here. Consider limiting prefill to explicit
  development builds. This finding does not establish access to a deployed system.
- The smoke run logged HTTP 404 for some auxiliary admin requests including
  questions, returns and payouts. The separate real journey verifies a user
  access change only. Consider adding explicit panel fixtures and assertions
  before treating smoke success as full dashboard coverage.
- The source review and validation preserved existing local Flutter changes
  and unrelated untracked files. No implementation, dependencies, tests,
  infrastructure or workflow definitions were changed for the documentation.

## 2027-01-01 — Finish, fix and four new features

Ten tasks: the last round's native Android check, two fixes, the
documentation, dashboard tests, lint rules, and then order search, a stock
forecast, delivery dates and cart reminders.

### 1. Native steps for the features of 2026-12-27

- New `frontend/integration_test/support/shop_reach_journey.dart`, in Thai at
  font scale 2.0 against the real API: comparing two products, sending a
  placed order to another address, a photo with a return and with a support
  request, a quantity discount, shipping from the list of waiting orders, and
  shop news up to the follower's notification.
- The harness did not compile (a missing import) and the journey had never
  run. Six reruns fixed its steps: scrolling back up to the search field and
  down to the result, confirming the photo preview, naming the carrier. No
  defect was found in the app.
- Verified: the whole journey passed on API 36, on its own, including the
  lists changed in 6. The complete runner passed after 10.

### 2. Dashboard sign-in without a prefilled account

- Problem: the sign-in form started with the demo administrator's email and
  password, and showed both below the button, in every build.
- Change: `SEEDED_ACCOUNT` is null unless Angular's build flag `ngDevMode` is
  on, so a production build drops the values from the bundle. Development
  builds still fill them in. CI fails when a production bundle contains the
  demo password.
- Verified: 154 dashboard tests with coverage, type and architecture checks,
  the production build (neither value is in `dist`).

### 3. Support requests of accounts deleted earlier

- Problem: deleting an account removes its support requests since 2026-12-27.
  Accounts deleted before that still had theirs.
- Change: migration v46 deletes the requests whose customer is a deleted
  account. It can be repeated. Requests without a matching account are kept.
  Photos came with the same change as the deletion, so no files are left.
- Verified: a MongoDB test runs the migration twice and checks what stays.

### 4. Documentation review, brought up to date

- The review of 2026-12-24 (entry above, with the walkthrough, 110 guides and
  five diagrams) was never committed, and 102 of its 220 code excerpts no
  longer matched the source: 57 had moved, 45 quoted changed code.
- Change: every excerpt is exact again. Nine guides described old behaviour
  and were corrected: batched product reads at checkout, slower order polling
  that pauses in the background, shop staff, sign-in notices, export format
  21, lazily loaded workspaces, private photo names, signed-out sessions and
  security emails. The feature map and overview cover migrations 39-46, the
  new collections, workers and features.
- New: `node docs/refresh-excerpts.mjs` reports excerpts that moved or
  changed; `--write` corrects the line numbers of moved ones.
- The review's finding about the prefilled dashboard login is fixed in 2, the
  one about unmocked smoke requests in 5.
- Verified: 220 of 220 excerpts, all relative links and heading anchors.
- Not verified: the diagrams were not rendered again.

### 5. Dashboard smoke tests cover every Operations panel

- Problem: flash sales, questions, returns, payouts and the two-step sign-in
  status had no mock data. Their requests got a 404 and the tests passed.
- Change: fixtures for all five, a test that reads the four panels, and a
  check in every mocked test that fails it when a request has no fixture.
- Verified: 11 smoke tests pass. With the returns fixture taken out, the
  report test fails and names `GET /admin/returns`.

### 6. Two more lint rules on, a third narrowed

- `perf_build_work` (18 findings) and `perf_listview_children` (27) are fixed
  and enforced; 55 rules are still off.
- New `AppSectionedList` (`lib/core/widget`): fixed widgets around rows that
  are only built near the screen. Questions, reviews, coupons, flash sales,
  payouts, devices, staff, news, orders, checkout and product pages use it.
- Forms scroll as one column instead of a lazy list, which takes fields that
  are far off the screen away, so a form could skip checking them.
- A chat no longer copies and reverses its messages on every redraw.
- `riverpod_watch_no_select`: 35 places now listen to just the value they use.
  76 findings are left and the rule stays off: those screens draw loading,
  error and data from one state, so there is nothing to narrow.
- Verified: analysis clean, 692 Flutter tests, and the journey in 1.

### 7. Order search for shops

- `GET /seller/orders` takes `search` (product, customer, tracking number, or
  the end of the order number) and `status`, with the rules of `GET /orders`;
  both lists share one filter in the repository, so they cannot drift apart.
- The shop's Orders tab has the search field and status chips of "My orders".
  The list is forgotten when the tab is left, and so is the search.
- Verified: unit, query plan and MongoDB tests for both sides; a widget test
  of the shop's tab. Not run natively yet: see the complete run after 10.

### 8. Stock forecast for shops

- New `GET /seller/stock-forecast`: the stock divided by the units paid for per
  day in the last 30 days, the first to run out first. A product added five
  days ago is measured over five days, and each variant has its own line.
  Nothing is stored and no worker runs.
- New page in the app, opened from the shop's Products tab; a product with less
  than a week left is in red, and tapping it opens the product to change the
  stock. Staff who manage products see it too.
- It is a plain average: a flash sale in the window makes the pace look faster,
  and the days a product was sold out make it look slower. The page says it
  goes by the last 30 days.
- Verified: unit tests of the sums, order and pages; a MongoDB test that an
  unpaid order does not count; widget tests. Not run natively yet.

### 9. Estimated delivery dates

- A shop sets the days until it hands a parcel over and the shortest and longest
  delivery in its storefront profile. Customers see the days on the product page,
  at checkout (per shop) and on the order until it is delivered.
- The server works the dates out, in Bangkok days; a shop on holiday is counted
  from the day it is back. An order keeps the dates it was placed with.
- The days are calendar days: weekends and public holidays are not skipped, and
  the seller is told so. An unpaid order counts from checkout, not payment.
- Fixed on the way: checkout always called delivery "Free" next to the address,
  though the total below included the shop's fee. It now names the fee.
- No migration: shops without the days show nothing, as before.
- Verified: unit tests (new year, time zone, holiday, limits), a MongoDB test
  that older apps keep the days and orders keep their dates, and widget tests in
  both languages. Not run natively yet.

### 10. Cart reminders

- A customer who leaves products in the cart for three days gets one
  notification; tapping it opens the cart. Changing the cart starts the wait
  again, reading it does not.
- It names only what can be bought now: in stock, not hidden, and from a shop
  that is not on holiday. With nothing left to buy, nothing is sent.
- "Cart reminders" under Notifications turns it off, in the inbox too. It is on
  by default, like review reminders.
- Carts left before this change (migration v47) are not reminded about until
  they change, so nobody hears about a very old cart.
- The privacy policy names the reminder in both languages and has a new version
  (2027-01-01): everybody is asked to accept it again. The export is format 22.
- Verified: unit tests, a MongoDB test (once per change, switched off, older apps
  keep the switch) and app tests. Not verified: a real push on a device.

### Closing checks

- Go unit tests, lint and the MongoDB suite, 701 Flutter tests, the deterministic
  journey, the dashboard checks, build and browser tests all passed.
- The complete native Android run passed on its second attempt; the first found
  two faults in the test harness (see the verification record). Order search,
  stock forecast, delivery dates and cart reminders have no native steps yet.

## 2027-01-01 — fourteenth list

### 1. Native steps for the last round

- A sixth Thai journey on Android covers the stock forecast, the shop's order
  search, delivery days (shop profile, checkout, order) and the cart reminder.
- The test fixture reminds of a cart after one minute instead of three days.
- Verified: the journey passed on its own on API 36 at font scale 2.0. The
  complete native run comes at the end of this list.

### 2. Why orders are cancelled

- The cancel dialog asks the customer why, with seven choices. It is optional:
  the button works without an answer, and older apps keep working.
- An order that was not paid in time, or whose payment was refused, gets its
  reason from the system. Orders cancelled before this count as "No reason given".
- The reason shows on the order for customer and shop. Shops see totals for the
  last 30 days under Analytics, admins for the chosen days under Sales.
- No migration; the figures use indexes that were already there.
- Verified: Go unit, lint and the whole MongoDB suite, 702 Flutter tests, 156
  dashboard tests. Not run natively yet.

### 3. Review summary and reading on

- Filtering by stars and by photos, with a count for each, already existed; the
  plan named it by mistake. What was missing is below.
- The product page now shows the average and a bar for each number of stars.
  The bars replace the star chips: tapping one filters, tapping it again undoes.
- Only the first five reviews could be read before, and at most 20 of a filtered
  choice. "Show more reviews" and "Load more" now reach all of them.
- App only; the API did not change.
- Verified: 703 Flutter tests, one of them reading two pages with a lost
  connection in between. Not run natively yet.

### 4. Copying a product

- "Copy product" in the shop's product list makes a new product with the same
  text, category, price, photos, variants and quantity discount, and opens it
  for changes. Staff who may change products can use it; the staff log names it.
- The copy is hidden and has no stock: the units belong to the original. It has
  no reviews, questions or sales.
- Followers are told when a copy is first shown, once.
- No migration: the new `unannounced` field is stored only when true.
- Verified: Go unit, lint, MongoDB suite, 704 Flutter tests. Not run natively yet.

### 5. A shop's days off

- In the storefront settings a shop marks weekdays and single dates it packs
  nothing. Packing days skip them; days on the way still count every day,
  because carriers keep working.
- A parcel packed "the same day" waits for the next working day when the shop is
  off. Dates already promised on placed orders do not change.
- Orders still come in on those days; closing the shop stays the holiday.
- The shop page lists the days. Public holidays are entered by the shop: several
  move every year, and a wrong built-in list would promise wrong dates.
- No migration; older apps that do not send the days keep them.
- Verified: Go unit, lint, MongoDB suite, Flutter tests. Not run natively yet.

### 6. Automatic chat answer

- Under Shop chats a shop writes one answer and its opening hours. A customer who
  writes outside them, on a day off (task 5) or during a holiday gets it, at most
  once in 12 hours per chat.
- The answer is marked as automatic for both sides. The customer's message stays
  the last one and unread, so the shop's list does not look answered.
- It is off until the shop switches it on. Hours that run past midnight are not
  supported.
- No migration; the export is now format 23.
- Verified: Go unit, lint, MongoDB suite, Flutter tests. Not run natively yet.

### 7. Specifications and size table

- The product form has a list of facts, with the common names one tap away, and a
  size table that is typed with commas or pasted from a spreadsheet and shown as a
  table right away.
- Shoppers see both under the description, and the comparison has a line for every
  fact. Names are matched whatever their case, but a Thai and an English name for
  the same fact stay two lines.
- Older apps, price files and copies keep the details. The file that adds products
  cannot set them. They are not searched.
- No migration: products without them stay as they are.
- Verified: Go unit, lint, MongoDB suite, Flutter tests. Not run natively yet.

### 8. A shop's own sections and featured products

- From its product list a shop picks up to 10 featured products and makes up to 10
  sections with a name of its own. Customers see them on the shop page above the
  bestsellers, in the shop's order.
- Every change is saved right away. Two people changing the page at the same time:
  the last one wins.
- Sections are not a filter of the product list below; that keeps the marketplace's
  categories. A section has one name, not one per language.
- The product tab's stock forecast button now stands beside the new one.
- No migration; the export is now format 24.
- Verified: Go unit, lint, MongoDB suite, Flutter tests, screenshot catalogue check.
  Not run natively yet.

### 9. Bundles

- A shop picks 2 to 5 products and a percentage. The product page shows the bundle
  with one button for all of it, and the checkout takes the discount off by itself.
- The order line keeps its unit price and says what the bundle took off it, so the
  receipt, the order page and the order file (new last column) explain the amount.
  Vouchers, the free-shipping threshold, commission, sales figures and partial
  refunds all count what was paid.
- Returning one product of a set refunds its own reduced price; the rest of the set
  keeps its discount.
- Discounts never add up: a flash sale or a reached quantity discount on a line
  leaves that line out. The quantity discount wins even where the set would save
  more.
- The cart does not show the discount yet, the checkout does. A bundle whose
  products have options has no button for all of it, as the options are chosen on
  each product's page. A bundle cannot be edited, only removed.
- Migration v48 (two indexes); the export is now format 25.
- Verified: Go unit, lint, MongoDB suite, Flutter tests, screenshot catalogue check.
  Not run natively yet.

### 10. Loyalty points

- A customer gets 1 point for every 100 baht paid for products, once the 14 days for
  returns are over and nothing is being returned or refunded. The checkout offers to
  use them, 1 baht each, for up to half of the products.
- The marketplace pays for points, not the shop: they are booked as a platform
  discount, so payouts do not change. The receipt and the order page name them.
- A refund takes back what the order earned and returns the points spent on it, by
  the refunded share. Points already spent when they are taken back are owed, and the
  next ones pay them first. Checkouts that are never paid give theirs back.
- Points expire one year after they were received, the oldest are used first. Points
  returned by a refund start a new year.
- The account has a page with the balance, the next expiry and the last 50 changes.
  Nobody is notified about new or expiring points yet, and expired points are not a
  line in the history.
- The privacy policy names points; its version stays 2027-01-01 because that version
  was never released.
- Migration v49; the export is now format 26.
- Verified: Go unit, lint, MongoDB suite, Flutter tests, screenshot catalogue check.
  Not run natively yet.

### After the ten: native steps and browser tests

- One more Android journey covers the new customer features (sizes, bundle, automatic
  answer, shop section, cancel reason, points page); the complete native run passes, after two
  fixes to the tests (a message over a button, too many sign-ins of one seller).
- The dashboard's browser tests had failed since the cancel reasons of task 2: their
  mock API lacked the new field. It has it now, and the test reads the table.
- Spending points has no native step: they are only given 14 days after a delivery.

## 2027-01-01 — fifteenth list

### 1. Native steps for points, review filter, product copy and days off

- One more Android journey: the shop copies a product (hidden, no stock) and sets
  Sunday off; the customer shows only the five-star reviews and pays 20 baht of the
  next order with the points the first one earned.
- Points are given 14 days after delivery, which no journey can wait for. The time is
  now a setting, `POINTS_DELAY_MINUTES`: the test server uses 0, and production
  refuses to start with less than the 14 days for returns.
- Verified: the journey passed alone on API 36 in Thai at font scale 2.0 without
  screen-reader findings; Go unit, lint and MongoDB suite.

### 2. Reminders before points and vouchers expire

- Points: two weeks before the first ones expire, one notification with everything
  that goes within a month, so weekly orders do not mean weekly reminders.
- Vouchers the customer saved: two days before they end, all of them in one
  notification. Left out: used or withdrawn ones, and ones saved less than a day ago.
  Rewards for following a shop are not reminded about.
- Tapping opens the points or the voucher page. One switch turns both off.
- The privacy policy names them; its version stays 2027-01-01 because that version was
  never released.
- Migration v50; the export is now format 27.
- Verified: Go unit, lint, MongoDB suite, Flutter tests. Not run natively yet.

### 3. Loyalty points in the admin sales report

- The Sales tab shows points given, taken back, spent, given back and expired in the
  chosen days, and how many customers can spend now, which is what the platform still
  has to pay for (1 point = 1 baht).
- Expired points are not a movement; they are what was left when a lot ran out.
- Points of deleted accounts go with the account and are not counted.
- Migration v51 covers the sum by time with an index.
- Verified: Go unit, lint, MongoDB suite, 157 dashboard tests, build, browser tests.

### 4. The customer confirms that an order arrived

- "I have received it" on a shipped order, with a question first. The order is delivered
  at that moment, so the 14 days for returns, the shop's payout hold and the wait for
  points start then.
- The shop is told. If the shop or the carrier marked it delivered first, nothing
  happens twice: one sale in the ledger, one notification.
- Verified: Go unit, lint, MongoDB suite; Flutter tests, also Thai at 320 px and 200%.

### 5. Alerts for orders that are not shipped in time

- A shop with delivery times promises a date, so the server now also keeps the day the
  parcel has to leave. The shop sees it on the order, in red once it is over.
- At 9 in the morning of that day the shop gets one notification with the number of
  orders to ship. The next morning each customer still waiting hears once that it takes
  longer, and can open the order and ask the shop.
- Not told: shops about orders placed the same day, customers within 24 hours of
  ordering, and anyone about orders of shops without delivery times.
- Migration v52; the export is format 28. Its documented version number was still 22
  in `openapi.yaml`; corrected.
- Verified: Go unit, lint, MongoDB suite, Flutter tests.

### 6. Change several products at once

- The shop ticks products (or all shown, at most 100) and hides them, shows them or
  moves them to another category. All change or none do.
- Products that are that way already stay untouched, and followers hear only about
  products that were never on sale.
- Staff who may change products can use it too; it is in the staff log.
- The S3 mock of the integration suite moved from port 9095 to 19095: another local
  project uses 9095.
- Verified: Go unit, lint, MongoDB suite, Flutter tests, catalogue tool tests.

### 7. Home page banners

- Admins write up to 10 banners in the dashboard's Products tab: title in both
  languages, optional text, picture, start and end, and what a tap opens.
- A banner can open a product, a shop or a category, never another website.
- Customers see the running ones on top of the home page; they do not move by
  themselves, and step aside while the customer searches or filters.
- Changes are audited, and two admins cannot overwrite each other.
- Verified: Go unit, lint, MongoDB suite, Flutter tests, dashboard tests, build, e2e.

### 8. Share the wishlist by a link

- A customer makes a link to the wishlist and sends it from the app; anyone with
  the link sees the products, in the app or as a page with their number.
- Nobody sees whose wishlist it is: the answers hold no name, email or id.
- Switching it off ends the link at once and for good; sharing again makes a new one.
- The code of the link is kept out of logs, traces, telemetry and the data export.
- Verified: Go unit, lint, MongoDB suite, Flutter tests, catalogue tool tests.

### 9. Shops cancel a paid order before shipping

- The shop's owner picks a reason and confirms. The customer gets everything back without
  waiting for an administrator, and is told. Staff cannot do it, since it pays money back.
- In one step the order is cancelled, its units go back into stock, the refund is opened
  and the audit log is written. Points come back with the refund. A voucher comes back
  once all orders that shared it are cancelled.
- The refund is sent by the worker, so a provider that does not answer only delays it. It
  stops repeating after 20 hours, before the provider could take it for a second refund.
- The order's progress now shows the payment, the cancellation with its reason, and the
  refund. Flash sale units and the sold count stay, as for other refunds.
- Integration tests wait up to a minute to drop their database: 15 seconds was too short
  twice while the other suites ran.
- Verified: Go unit, lint, MongoDB suite with the mock provider, Flutter tests, dashboard
  tests. A real provider was not used.

### 10. Load test of bundles and points

- `backend/scripts/offers-load-test.ps1` measures in about a minute what bundles and
  points add to a checkout, on its own disposable stack.
- Bundles add nothing measurable. Points added about 17 ms to a checkout and 23 ms to
  a cancellation, because each small lot of points was written by itself.
- Lots are now read and written together: about 7 ms each way instead. Numbers are in
  [perf-log.md](perf-log.md).
- Verified: two runs before and after, Go unit, lint, MongoDB suite.

### CI format fix (2027-01-02)

- The frontend run of `fdc3eb9` stopped at its format check: three Dart files were not
  formatted. Only line breaks changed.
- Verified: CI's own format command, `dart analyze`, the changed test file.

### Native taps that missed their button (2027-01-02)

- The native rewards journey failed when it tapped the five-star filter: the page moved
  after the scroll, and the row slipped under the app bar. Another run missed "Save
  storefront", which the "copied" message still covered.
- `ShoppingTest.revealAndTap` brings the target to the middle, waits until it stays still
  and nothing covers it, then taps. The star filters of two journeys, the day off and its
  save button use it. Other taps still use `reveal`.
- Verified: a late page shift reproduced in a throwaway widget test (the old way missed,
  the new one did not), the rewards journey twice on Android (API 36, Thai at font scale
  2.0) without a missed tap, the star and photo filters of the team journey, `dart analyze`.
- Not verified: the complete native run, and the rest of the team journey, which needs the
  runner script to switch the network off.

## 2027-01-02 — CI, native coverage, upkeep and two features

Ten tasks: make CI trustworthy, cover the newest features on Android, upkeep, cancelling
a part of an order and banner statistics.

### 1. Transactions that stayed open after their caller left

- CI failed because dropping a test's database took over a minute. It was not load: a
  transaction was still open and kept its locks, until MongoDB ends it after 60 seconds.
- A worker or request cancelled during the first statement of a transaction sent its abort
  on another connection, and it could arrive before the statement. This could also happen
  in production, where the order, product or account stayed locked for up to a minute.
- Statements now run to their end and the transaction is aborted right after when the
  caller is gone. The client's operation timeout (30 seconds) still bounds each one.
- CI now runs the MongoDB tests of the repository package too.
- Verified: two tests repeated side by side hung several drops before, and none of 120
  after (slowest 0.27 s); a new test fails without the fix; Go unit, lint and the MongoDB
  suite pass. `TestRedisBucketEnforcesBurstAndRefills` failed in that run and once in 30
  repeats: its 250 ms wait is short for the clock of Docker on this PC. Not changed here.

### 2. The native shop news step

- On CI the follower opened the shop from the notice and the test never saw the message.
  The page had loaded it: the shop's vouchers, which load above it, had pushed it below
  the screen. A fast machine saw it before that. The app was right, the test was not.
- The step now scrolls to the message.
- Verified: with a pause added for the check, the message was built but off the screen;
  the complete native run then passed (see the next entry).

### 3. Native taps that cannot miss silently

- 78 places that scrolled to a button and tapped it now use `revealAndTap`, which waits
  until the button stays still and nothing covers it.
- A tap that misses its button fails the native tests at that line. Before, it only printed
  a warning and the test failed later at a wait, far from the cause.
- Verified: `dart analyze`; the complete native run on Android (API 36, Thai at font scale
  2.0): English sign-in and all nine shopping journeys, without a missed tap.

### 4. Native steps for the customer: banner, shared wishlist, parcel received

- Two bugs in the app, found by the new steps and fixed in their own commit:
  - The sheet with the wishlist's link opened inside the tab, so the floating tab bar
    covered its button. It now opens above the bar.
  - A page opened over the tabs looked for its photo on every tab, also those nobody sees.
    With one product on two tabs, Flutter stops a debug build and a release build can fly the
    wrong photo. Only the open tab takes part now.
  - Both have a widget test that fails without its fix.
- `customer_service_journey.dart`: a banner opens its product; the wishlist is shared by a
  link, opened, and the link taken back (404); a customer confirms that a parcel arrived.
- `journey_fixture.dart` holds the accounts, products and orders the new journeys need.
- Verified on Android (API 36, Thai at font scale 2.0). The phone's own share sheet is
  replaced, because a test cannot tap it.

### 5. Native steps for the shop: several products at once, cancelling a paid order

- `shop_upkeep_journey.dart`: the shop hides two products together and shows them again; it
  cancels a paid order as out of stock; the order is refunded, the units are back in stock
  and the points back with the customer, who opens the notice about it.
- Verified on Android (API 36, Thai at font scale 2.0), together with the steps of entry 4.

### 6. Waiting dependency updates

- Applied from Dependabot's pull requests #13 to #18: gin 1.13, gin-contrib/cors 1.7.13,
  Grafana 13.4.1, `setup-go` v7, `setup-java` v6, `path_provider` 2.1.7, `flutter_stripe` 17.
  Pull request #5 (services) is out of date: `main` already has its versions. Dependabot
  closes them by itself once this is pushed.
- `flutter_stripe` 17 has breaking changes its release page leaves out: Android 7.0 (API 24)
  at least, compileSdk 37, Gradle plugin 9.1.1 and Gradle 9.3.1. The app already has them, and
  uses neither the address sheet nor the changed error codes. iOS was not built.
- #13 had failed on a native step that is fixed since, not because of `setup-java`.
- Verified: Go tests, lint, govulncheck and the integration suite; the monitoring check and a
  start of Grafana 13.4.1 with our dashboards; 754 Flutter tests; an Android build and run of
  the two new journeys. Payments ran on the mock provider, so Stripe itself was not called.
  The two workflow actions only run on GitHub.

### 9. A shop cancels only some products of a paid order

- `POST /seller/orders/{id}/cancel` takes `items`. Those lines first become an order of their
  own in the same checkout (`split_from`), then go through the cancel that exists: full refund
  of that order without an admin, units back in stock, audit, notice. The rest keeps its number
  and shipping fee and ships; payouts, returns and receipts needed no special case.
- Money: both orders always add up to the first one, to the satang. The cancelled part takes
  its share of the discounts and whole points, never the shipping fee. A voucher comes back
  once all orders that used it are cancelled; points follow the refund.
- Only whole lines, not some units of one. Sending it twice changes nothing; naming every line
  cancels the whole order.
- A checkout can now have two orders of one shop, so putting units back looks at the order's
  own lines. The export is at format 31.
- App: the cancel dialog lists the products when there are several; the customer reads which
  order the cancelled products were bought in.
- The order counts one more in reports that count orders; the amounts stay the same.
- Verified: Go unit tests and the whole integration suite, with a new test for voucher, points,
  stock, double sending and cancelling the rest afterwards; lint; 754 Flutter tests, with the
  dialog in Thai at 200% text. No native step for it yet.

### 7. Lint rules with few findings

- The counts in `analysis_options.yaml` were from the adoption; counted again, the ten rules had
  71 findings. Five rules are enforced now, 50 are still off.
- Fixed in code: the cart, the chat's automatic answer and the shop page lost their wide
  `copyWith` (the shop page's state moved from the domain to its provider); the photo upload's
  interface no longer shares a file with its Dio code; the address form and the shop profile
  start filled in instead of being filled while drawing.
- Five places keep an `// ignore` with the reason: three timers and streams that belong to what
  was just loaded, the gradient text's mask, and the Firebase constants.
- Still off, with the reason in the file: two that contradict other rules or this project's
  design, one that needs freezed, and two (37 findings) that need state moved out of forms.
- Found and fixed on the way: while a shop profile was saved the form gave way to a spinner, and
  a failed save to an error page. Now the form stays with what was typed and says what failed.
  Its new test fails on the old code.
- Verified: `dart analyze` clean, all Flutter tests.

### 10. How often home page banners are shown and tapped

- Every banner now has an `id` from the server, which stays when it is edited or moved. Banners
  saved before get a fixed one from their titles and link until the list is saved again.
- `POST /banners/views` (signed in, limited per account) adds to `home_banner_totals`: banner
  id, shown, tapped. Nothing says who it was, so the privacy policy and the export stay as they
  are. Banners that do not run now are left out; removing a banner removes its totals.
- App: a banner counts once it is at least half on screen, once until the app starts again or
  another account signs in, sent together after two seconds. A number that cannot be sent is
  dropped, so the totals are a little low rather than too high.
- Dashboard: each saved banner shows its totals and the share tapped. Only admins read them.
- A signed-in account could inflate the numbers by sending them itself; the limit keeps that
  small, and nothing but this display uses them.
- Verified: an integration test (what is stored, moving, copying and removing banners, refusals),
  a widget test for counting, 162 Angular tests, build and browser tests, all suites.

### Found by the catalogue: photos a screen reader could not open

- Photos in reviews and chats were announced as buttons, but the label's `excludeSemantics`
  also removed the tap. They also merged into the text around them, so the photo could not be
  reached by itself. Both are elements of their own now and pass the tap on.
- The "Helpful" button's state had moved to the whole review, which was read as a switch.
- The tests tap and read them the way a screen reader does and fail without the fixes.

### 8. A new screenshot catalogue

- `npm run screens` seeds two home page banners with a few views, and the demo shop's paid order
  has two products. New pictures: the banner, confirming a parcel, sharing the wishlist by a
  link, choosing several products, cancelling some products of an order, and the banner totals
  in the dashboard.
- Older entries that no longer showed what they name were repaired: the review photo, the
  product's questions, and the results of a category and a search.
- The pictures and the book are kept outside the repository, in `Project Screenshot`.
