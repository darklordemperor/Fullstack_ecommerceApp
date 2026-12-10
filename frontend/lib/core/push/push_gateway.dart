import 'package:ecommerce_frontend/core/telemetry/firebase_config.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'push_gateway.g.dart';

/// A push notification as the app reads it: what the device showed and the
/// data the server attached (`type`, and ids such as `product_id`).
class PushMessage {
  const PushMessage({required this.title, required this.body, this.data = const {}});

  factory PushMessage.fromRemote(RemoteMessage message) => PushMessage(
        title: message.notification?.title ?? '',
        body: message.notification?.body ?? '',
        data: message.data.map((key, value) => MapEntry(key, '$value')),
      );

  final String title;
  final String body;
  final Map<String, String> data;

  /// The title and body on separate lines, skipping an empty one.
  String get displayText => [title, body].where((line) => line.trim().isNotEmpty).join('\n');
}

/// The device side of push notifications: permission, the device token and
/// the messages the platform delivers. Faked in tests; a no-op unless this
/// build turns push on (see [FirebaseConfig.pushActive]).
abstract interface class PushGateway {
  /// Whether this build can receive pushes at all.
  bool get isAvailable;

  /// Asks for permission to show notifications (Android 13+, iOS). True
  /// when the user allowed them, or the platform needs no permission.
  Future<bool> requestPermission();

  /// The device token to register with the server; null when the platform
  /// has none (yet).
  Future<String?> token();

  /// New tokens the platform issued for this device.
  Stream<String> get tokenRefreshes;

  /// Messages received while the app is in the foreground. The platform shows
  /// nothing for these, so the app does.
  Stream<PushMessage> get foregroundMessages;

  /// Notifications the user tapped while the app was in the background.
  Stream<PushMessage> get openedMessages;

  /// The notification whose tap launched the app, if any.
  Future<PushMessage?> initialMessage();

  /// Invalidates this device's token, so nothing more is delivered to it.
  Future<void> deleteToken();
}

/// Push for builds without Firebase: nothing is requested or delivered.
class DisabledPushGateway implements PushGateway {
  const DisabledPushGateway();

  @override
  bool get isAvailable => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<String?> token() async => null;

  @override
  Stream<String> get tokenRefreshes => const Stream.empty();

  @override
  Stream<PushMessage> get foregroundMessages => const Stream.empty();

  @override
  Stream<PushMessage> get openedMessages => const Stream.empty();

  @override
  Future<PushMessage?> initialMessage() async => null;

  @override
  Future<void> deleteToken() async {}
}

/// Firebase Cloud Messaging. Needs the default Firebase app, which
/// [PushSetup.init] creates before the app starts.
class FirebasePushGateway implements PushGateway {
  const FirebasePushGateway(this._messaging);

  final FirebaseMessaging _messaging;

  @override
  bool get isAvailable => true;

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return switch (settings.authorizationStatus) {
      AuthorizationStatus.authorized || AuthorizationStatus.provisional => true,
      AuthorizationStatus.denied ||
      AuthorizationStatus.notDetermined ||
      AuthorizationStatus.deniedPermanently =>
        false,
    };
  }

  // firebase_messaging 17 deprecates the token API in favour of register(),
  // which yields a Firebase Installation ID. The backend FCM v1 adapter sends
  // to registration tokens, so this stays until both sides move together.
  @override
  // ignore: deprecated_member_use
  Future<String?> token() => _messaging.getToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRefreshes => _messaging.onTokenRefresh;

  @override
  Stream<PushMessage> get foregroundMessages => FirebaseMessaging.onMessage.map(PushMessage.fromRemote);

  @override
  Stream<PushMessage> get openedMessages =>
      FirebaseMessaging.onMessageOpenedApp.map(PushMessage.fromRemote);

  @override
  Future<PushMessage?> initialMessage() async {
    final message = await _messaging.getInitialMessage();
    if (message == null) return null;
    return PushMessage.fromRemote(message);
  }

  @override
  // ignore: deprecated_member_use
  Future<void> deleteToken() => _messaging.deleteToken();
}

/// Prepares Firebase for push before the app starts, the way telemetry does.
abstract final class PushSetup {
  static Future<void> init() async {
    if (!FirebaseConfig.pushEnabled) {
      debugPrint('Push notifications disabled for this build.');
      return;
    }
    if (kIsWeb) {
      debugPrint('Push notifications are not available on the web build yet.');
      return;
    }
    if (!FirebaseConfig.isConfigured) {
      throw StateError(
        'PUSH_ENABLED=true requires Firebase identifiers for the current platform.',
      );
    }
    await FirebaseConfig.ensureApp();
  }
}

@Riverpod(keepAlive: true)
PushGateway pushGateway(Ref ref) => FirebaseConfig.pushActive
    ? FirebasePushGateway(FirebaseMessaging.instance)
    : const DisabledPushGateway();
