import 'dart:async';

import 'package:ecommerce_frontend/core/config/env_config.dart';
import 'package:ecommerce_frontend/core/telemetry/firebase_config.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

abstract final class Crash {
  static bool _firebaseReady = false;
  static bool _crashlyticsReady = false;

  static Future<void> init() async {
    if (!FirebaseConfig.enabled) {
      debugPrint('Firebase telemetry disabled for this build.');
      return;
    }
    if (!FirebaseConfig.isConfigured) {
      throw StateError(
        'TELEMETRY_ENABLED=true requires Firebase identifiers for the current '
        'platform.',
      );
    }

    await Firebase.initializeApp(options: FirebaseConfig.options);
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
    await FirebasePerformance.instance.setPerformanceCollectionEnabled(true);
    _firebaseReady = true;
    if (!kIsWeb) {
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      _crashlyticsReady = true;
    }

    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      unawaited(
        error(
          details.exception,
          details.stack ?? StackTrace.current,
          fatal: true,
          reason: 'flutter_framework',
        ),
      );
    };
    PlatformDispatcher.instance.onError = (exception, stack) {
      unawaited(
        error(
          exception,
          stack,
          fatal: true,
          reason: 'platform_dispatcher',
        ),
      );
      return true;
    };

    unawaited(
      AnalyticsLog.event(
        'app_started',
        parameters: {'environment': EnvConfig.current.name},
      ),
    );
  }

  static Future<void> log(String message) async {
    if (!_crashlyticsReady) return;
    try {
      await FirebaseCrashlytics.instance.log(message);
    } catch (error, stack) {
      debugPrint('Unable to write Crashlytics breadcrumb: $error\n$stack');
    }
  }

  static Future<void> error(
    Object exception,
    StackTrace stack, {
    bool fatal = false,
    String? reason,
    Map<String, Object?> information = const {},
  }) async {
    if (!_crashlyticsReady) return;
    try {
      await FirebaseCrashlytics.instance.recordError(
        exception,
        stack,
        fatal: fatal,
        reason: reason,
        information: information.entries.map((entry) => '${entry.key}=${entry.value ?? 'null'}'),
      );
    } catch (recordingError, recordingStack) {
      debugPrint(
        'Unable to record Crashlytics error: '
        '$recordingError\n$recordingStack',
      );
    }
  }
}

abstract final class AnalyticsLog {
  static Future<void> event(
    String name, {
    Map<String, Object>? parameters,
  }) async {
    if (!Crash._firebaseReady) return;
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (error, stack) {
      await Crash.error(
        error,
        stack,
        reason: 'analytics_event_failed',
        information: {'event_name': name},
      );
    }
  }

  static Future<void> screen(String name) async {
    if (!Crash._firebaseReady) return;
    try {
      await FirebaseAnalytics.instance.logScreenView(screenName: name);
    } catch (error, stack) {
      await Crash.error(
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
    if (!Crash._firebaseReady) return;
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
      await Crash.error(
        error,
        stack,
        reason: 'performance_trace_failed',
        information: {'method': method, 'route': route},
      );
    }
  }
}

final class TelemetryNavigatorObserver extends NavigatorObserver {
  void _record(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (name == null || name.isEmpty) return;
    unawaited(AnalyticsLog.screen(name));
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _record(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _record(previousRoute);
  }

  @override
  void didReplace({
    Route<dynamic>? newRoute,
    Route<dynamic>? oldRoute,
  }) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _record(newRoute);
  }
}
