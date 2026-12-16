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
