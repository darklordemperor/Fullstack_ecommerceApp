import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Build-time Firebase configuration.
///
/// Values are public Firebase app identifiers, not secrets. Telemetry remains
/// disabled unless TELEMETRY_ENABLED=true and all required identifiers for the
/// current platform are present.
// Constants of the build, not a service with state.
// ignore: flutter_skill_lints/service_static_side_effect
abstract final class FirebaseConfig {
  static const enabled = bool.fromEnvironment('TELEMETRY_ENABLED');

  /// Phone push notifications (Firebase Cloud Messaging). Off unless
  /// PUSH_ENABLED=true and the identifiers below are complete, so development,
  /// CI and the Android journey run without Firebase.
  static const pushEnabled = bool.fromEnvironment('PUSH_ENABLED');
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const messagingSenderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const webAppId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
  static const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const storageBucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
  static const measurementId = String.fromEnvironment('FIREBASE_MEASUREMENT_ID');
  static const iosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');

  static String get appId {
    if (kIsWeb) return webAppId;
    return switch (defaultTargetPlatform) {
      .android => androidAppId,
      .iOS => iosAppId,
      _ => '',
    };
  }

  static bool get isSupportedPlatform =>
      kIsWeb || defaultTargetPlatform == .android || defaultTargetPlatform == .iOS;

  static bool get isConfigured =>
      isSupportedPlatform &&
      apiKey.isNotEmpty &&
      projectId.isNotEmpty &&
      messagingSenderId.isNotEmpty &&
      appId.isNotEmpty;

  /// Whether this build delivers push notifications. Web push also needs a
  /// messaging service worker and a VAPID key, which the app does not ship
  /// yet, so push covers Android and iOS.
  static bool get pushActive => pushEnabled && isConfigured && !kIsWeb;

  /// Initializes the default Firebase app once; telemetry and push share it.
  static Future<FirebaseApp> ensureApp() async {
    if (Firebase.apps.isNotEmpty) return Firebase.app();
    return Firebase.initializeApp(options: options);
  }

  static FirebaseOptions get options {
    if (!isConfigured) {
      throw StateError(
        'Firebase is enabled but the current platform configuration '
        'is unsupported or incomplete.',
      );
    }
    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
      authDomain: authDomain.isEmpty ? null : authDomain,
      storageBucket: storageBucket.isEmpty ? null : storageBucket,
      measurementId: measurementId.isEmpty ? null : measurementId,
      iosBundleId: iosBundleId.isEmpty ? null : iosBundleId,
    );
  }
}
