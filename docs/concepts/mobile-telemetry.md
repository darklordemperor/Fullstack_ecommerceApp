# Does every app session appear in Firebase?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client integration and release

The app can run without an active Firebase connection.

```mermaid
flowchart TD
    A["Enabled and initialized"] --> B["Record API attributes"]
    B --> C["Submit trace"]
```

## Follow the implementation

Collection is gated by the enabled setting and an initialized Firebase app. The performance helper records method, route, outcome, status and duration.

[telemetry.dart · L15–24](../../frontend/lib/core/telemetry/telemetry.dart#L15-L24)

```dart
bool get _telemetryReady => FirebaseConfig.enabled && Firebase.apps.isNotEmpty;

abstract final class AnalyticsLog {
  /// Turns on analytics and performance collection; call after [Crash.init],
  /// which starts Firebase.
  static Future<void> init() async {
    if (!_telemetryReady) return;
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
    await FirebasePerformance.instance.setPerformanceCollectionEnabled(true);
    unawaited(event('app_started', parameters: {'environment': EnvConfig.current.name}));
```

## Outcome and limits

A disabled configuration exits early. An instrumentation error goes to crash reporting. A local test of attribute construction cannot demonstrate remote ingestion. Use route templates and keep personal details out of diagnostics.

[telemetry.dart · L64–75](../../frontend/lib/core/telemetry/telemetry.dart#L64-L75)

```dart
if (!_telemetryReady) return;
try {
  final trace = FirebasePerformance.instance.newTrace('api_request');
  await trace.start();
  trace.putAttribute('method', method);
  trace.putAttribute('route', route);
  trace.putAttribute('successful', successful.toString());
  trace.setMetric('status_code', statusCode);
  trace.setMetric('duration_ms', durationMilliseconds);
  await trace.stop();
} catch (error, stack) {
  Crash.error(
```

## Check it

Inspect the guard before starting a trace and compare the millisecond metric with the server histogram in seconds. See the Firebase setup guide for activation.

Related · [Why is a trace ID missing in Jaeger?](trace-sampling.md)

---

Previous · [Why can the emulator reach a server that the browser cannot?](mobile-endpoints.md)

Next · [Does a successful mobile build put the app in a store?](release-builds.md)
