import 'package:ecommerce_frontend/core/telemetry/crash_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('without telemetry, Crash starts, logs and reports without touching Firebase', () async {
    final frameworkHandler = FlutterError.onError;
    await Crash.init();
    expect(
      FlutterError.onError,
      same(frameworkHandler),
      reason: 'error hooks are installed only with telemetry on',
    );
    Crash.log('checkout.start');
    Crash.error(StateError('boom'), .current, reason: 'test', information: {'k': 1});
  });
}
