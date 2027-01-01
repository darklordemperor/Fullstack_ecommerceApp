import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'settle.dart';

/// Lists and scrolling columns, but not the scrolling inside a text field.
final _scrollViews = find.byWidgetPredicate(
  (widget) => widget is ScrollView || widget is SingleChildScrollView,
);

/// Drags the last scrolling page until [finder] is built and fully inside the
/// window, then lets it settle. Lazily built lists do not build widgets far
/// below the fold, and hitTestable() alone accepts widgets just below it.
Future<void> revealInList(WidgetTester tester, Finder finder, {double step = 120}) async {
  bool onScreen() {
    if (finder.evaluate().isEmpty) return false;
    final rect = tester.getRect(finder.first);
    final window = tester.view.physicalSize / tester.view.devicePixelRatio;
    return rect.top >= 0 && rect.bottom <= window.height;
  }

  for (int attempt = 0; attempt < 40 && !onScreen(); attempt++) {
    await tester.drag(_scrollViews.last, Offset(0, -step));
    await tester.pumpUntilSettled();
  }
  expect(onScreen(), isTrue, reason: 'could not scroll $finder on screen');
}

/// Reveals [finder] in the list and taps it.
Future<void> tapInList(WidgetTester tester, Finder finder) async {
  await revealInList(tester, finder);
  await tester.tap(finder);
  await tester.pumpUntilSettled();
}
