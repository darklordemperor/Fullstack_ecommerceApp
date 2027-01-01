# Why did the shopping tabs disappear while scrolling?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client integration and release

Mali scrolls down the catalog to see more products.

```mermaid
flowchart TD
    A["Vertical scroll"] --> B["Choose bar visibility"]
    B --> C["Keep final row reachable"]
```

## Follow the implementation

Reverse vertical scrolling hides the floating bar. Scrolling up or switching tabs reveals it. A horizontal product rail does not trigger this handler.

[main_navigation_shell.dart · L216–234](../../frontend/lib/core/router/main_navigation_shell.dart#L216-L234)

```dart
void didUpdateWidget(MainHideOnScrollScaffold oldWidget) {
  super.didUpdateWidget(oldWidget);
  if (oldWidget.currentIndex != widget.currentIndex) _hidden = false;
}

bool _onScroll(UserScrollNotification notification) {
  // Only the page's own vertical scrolling: not a horizontal product rail.
  if (notification.metrics.axis != .vertical) return false;
  final hidden = switch (notification.direction) {
    // Content moving up: the shopper is reading on. This arrives as the
    // drag starts, before the list has moved.
    .reverse => true,
    .forward => false,
    // Settled: stay as it was, except back at the top.
    .idle => _hidden && notification.metrics.pixels > notification.metrics.minScrollExtent,
  };
  if (hidden != _hidden) setState(() => _hidden = hidden);
  return false;
}
```

## Outcome and limits

The overlay can otherwise cover the last control. Lists with custom padding use the bottom inset helper. Keyboard space and the navigation bar require separate checks.

[scroll_insets.dart · L12–17](../../frontend/lib/core/extensions/scroll_insets.dart#L12-L17)

```dart
double get bottomInset => MediaQuery.paddingOf(this).bottom;

/// [padding] with [bottomInset] added to its bottom edge, so the last
/// item scrolls clear of the tab bar.
EdgeInsets clearBottomInset(EdgeInsets padding) =>
    padding.copyWith(bottom: padding.bottom + bottomInset);
```

## Check it

Inspect the idle case at the top and run `flutter test --no-pub test/tab_bar_overlay_test.dart` in frontend. Verify the bottom item remains reachable when the bar returns.

Related · [Can a guest open a shared product?](routing.md)

---

Previous · [What if a shop name looks like a spreadsheet formula?](csv-export.md)

Next · [Will a narrow screen still have usable controls?](accessibility.md)
