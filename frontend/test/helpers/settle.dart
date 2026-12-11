import 'package:flutter_test/flutter_test.dart';

/// `pumpAndSettle` with a bounded wait: the same 100 ms frames, but a test
/// whose animation never ends fails after [settleTimeout] instead of the
/// framework's ten-minute default.
extension BoundedSettle on WidgetTester {
  static const settleTimeout = Duration(seconds: 10);

  Future<int> pumpUntilSettled() =>
      pumpAndSettle(const Duration(milliseconds: 100), .sendSemanticsUpdate, settleTimeout);
}
