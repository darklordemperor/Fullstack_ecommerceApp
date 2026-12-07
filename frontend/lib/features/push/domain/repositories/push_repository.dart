import 'package:ecommerce_frontend/features/push/domain/entities/push_preferences.dart';

/// The signed-in user's push devices and preferences on the server.
abstract interface class PushRepository {
  /// Registers this device's [token] for the signed-in user. Idempotent; a
  /// token belongs to the account that registered it last.
  Future<void> registerToken(String token);

  /// Stops pushes to [token].
  Future<void> deleteToken(String token);

  Future<PushPreferences> preferences();

  /// Stores [preferences] and returns what the server kept.
  Future<PushPreferences> updatePreferences(PushPreferences preferences);
}
