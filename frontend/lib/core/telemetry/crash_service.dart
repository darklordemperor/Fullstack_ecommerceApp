import 'dart:async';

import 'package:ecommerce_frontend/core/telemetry/firebase_config.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Crash reporting, and the only code that talks to Crashlytics. [init] runs
/// once in `main()` before `runApp`; everything else calls [log] and
/// [error], which do nothing in builds without telemetry.
abstract final class Crash {
  /// Telemetry is on for this build and Firebase started. Derived, not
  /// stored: nothing here is mutable global state.
  static bool get _ready => FirebaseConfig.enabled && !kIsWeb && Firebase.apps.isNotEmpty;

  /// Starts Firebase for telemetry and sends uncaught errors to Crashlytics
  /// through the SDK's own handlers (framework errors, and async errors that
  /// reach the platform dispatcher, which replaces a guarded zone). A build
  /// with telemetry on but no Firebase identifiers fails here, at start.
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
    await FirebaseConfig.ensureApp();
    if (kIsWeb) return;
    final crashlytics = FirebaseCrashlytics.instance;
    await crashlytics.setCrashlyticsCollectionEnabled(true);
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (exception, stack) {
      _send(crashlytics.recordError(exception, stack, fatal: true, reason: 'uncaught_async'));
      return true;
    };
  }

  /// A breadcrumb shown with the next report. No personal data.
  static void log(String message) {
    if (!_ready) return;
    _send(FirebaseCrashlytics.instance.log(message));
  }

  /// Reports [exception]; [information] adds context lines. No personal data.
  static void error(
    Object exception,
    StackTrace stack, {
    bool fatal = false,
    String? reason,
    Map<String, Object?> information = const {},
  }) {
    if (!_ready) {
      debugPrint('${reason ?? 'error'}: $exception');
      return;
    }
    _send(
      FirebaseCrashlytics.instance.recordError(
        exception,
        stack,
        fatal: fatal,
        reason: reason,
        information: [for (final entry in information.entries) '${entry.key}=${entry.value ?? ''}'],
      ),
    );
  }

  static void _send(Future<void> report) => unawaited(_settle(report));

  /// A report that fails to send must not become an error of its own.
  static Future<void> _settle(Future<void> report) async {
    try {
      await report;
    } on Exception catch (failure, failureStack) {
      debugPrint('Crash report failed: $failure\n$failureStack');
    }
  }
}
