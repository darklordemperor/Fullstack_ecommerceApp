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
