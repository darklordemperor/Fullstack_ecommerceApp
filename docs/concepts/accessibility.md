# Will a narrow screen still have usable controls?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client integration and release

A tablet in split-screen can have less space than a phone.

```mermaid
flowchart TD
    A["Window width"] --> B["Adapt layout"]
    B --> C["Check semantics and contrast"]
```

## Follow the implementation

The Flutter window class uses available width. Compact ends at 600 logical pixels and expanded begins at 840.

[responsive.dart · L18–25](../../frontend/lib/core/responsive.dart#L18-L25)

```dart
WindowClass get windowClass {
  final width = windowSize.width;
  if (width < 600) return .compact; // phones, narrow panes
  if (width < 840) return .medium; // large phones, small tablets
  return .expanded; // tablets, desktop, wide windows
}

bool get isCompact => windowClass == .compact;
```

## Outcome and limits

The widget checks exercise labels, Android tap targets and text contrast on covered screens. They cannot establish screen-reader quality on every route or native keyboard behavior with scaled Thai text.

[accessibility_guidelines_test.dart · L162–167](../../frontend/test/accessibility_guidelines_test.dart#L162-L167)

```dart
  await tester.pumpUntilSettled();
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  semantics.dispose();
});
```

## Check it

Run `flutter test --no-pub test/accessibility_guidelines_test.dart` in frontend. Compare those assertions with the native Android record and the Angular contrast script.

Related · [How does a Thai product name display in English mode?](localization.md)

---

Previous · [Why did the shopping tabs disappear while scrolling?](floating-tabs.md)

Next · [Why can the emulator reach a server that the browser cannot?](mobile-endpoints.md)
