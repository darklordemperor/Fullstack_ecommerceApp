import 'dart:async';

import 'package:ecommerce_frontend/core/config/env_config.dart';
import 'package:ecommerce_frontend/core/telemetry/crash_service.dart';
import 'package:ecommerce_frontend/core/telemetry/firebase_config.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:material_ui/material_ui.dart';

export 'package:ecommerce_frontend/core/telemetry/crash_service.dart';

/// Telemetry is on for this build and Firebase started (push may start
/// Firebase in a build without telemetry, so both are checked).
bool get _telemetryReady => FirebaseConfig.enabled && Firebase.apps.isNotEmpty;

abstract final class AnalyticsLog {
  /// Turns on analytics and performance collection; call after [Crash.init],
  /// which starts Firebase.
  static Future<void> init() async {
    if (!_telemetryReady) return;
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
    await FirebasePerformance.instance.setPerformanceCollectionEnabled(true);
    unawaited(event('app_started', parameters: {'environment': EnvConfig.current.name}));
  }

  static Future<void> event(String name, {Map<String, Object>? parameters}) async {
    if (!_telemetryReady) return;
    try {
      await FirebaseAnalytics.instance.logEvent(name: name, parameters: parameters);
    } catch (error, stack) {
      Crash.error(
        error,
        stack,
        reason: 'analytics_event_failed',
        information: {'event_name': name},
      );
    }
  }

  static Future<void> screen(String name) async {
    if (!_telemetryReady) return;
    try {
      await FirebaseAnalytics.instance.logScreenView(screenName: name);
    } catch (error, stack) {
      Crash.error(
        error,
        stack,
        reason: 'analytics_screen_failed',
        information: {'screen_name': name},
      );
    }
  }
}

abstract final class PerformanceLog {
  static Future<void> httpRequest({
    required String method,
    required String route,
    required int statusCode,
    required int durationMilliseconds,
    required bool successful,
  }) async {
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
        error,
        stack,
        reason: 'performance_trace_failed',
        information: {'method': method, 'route': route},
      );
    }
  }
}

final class TelemetryNavigatorObserver extends NavigatorObserver {
  void _record(Route<Object?>? route) {
    final name = route?.settings.name;
    if (name == null || name.isEmpty) return;
    unawaited(AnalyticsLog.screen(name));
  }

  @override
  void didPush(Route<Object?> route, Route<Object?>? previousRoute) {
    super.didPush(route, previousRoute);
    _record(route);
  }

  @override
  void didPop(Route<Object?> route, Route<Object?>? previousRoute) {
    super.didPop(route, previousRoute);
    _record(previousRoute);
  }

  @override
  void didReplace({Route<Object?>? newRoute, Route<Object?>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _record(newRoute);
  }
}
