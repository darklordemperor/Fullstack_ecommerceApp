import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  testWidgets('settling stops at the bound when an animation never ends', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Center(child: CircularProgressIndicator())));
    final started = tester.binding.clock.now();

    FlutterError? timedOut;
    try {
      await tester.pumpUntilSettled();
    } on FlutterError catch (error) {
      timedOut = error;
    }
    expect(timedOut, isNotNull, reason: 'an endless animation must not settle');

    final waited = tester.binding.clock.now().difference(started);
    expect(waited, lessThanOrEqualTo(BoundedSettle.settleTimeout + const Duration(seconds: 1)));
    // Leave the endless spinner so the test can end cleanly.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('settling returns once animations finish', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Center(child: Text('done'))));
    expect(await tester.pumpUntilSettled(), greaterThan(0));
  });
}
