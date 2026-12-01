import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'session_token_datasource.g.dart';

/// Keys for values persisted in platform secure storage.
abstract final class StorageKeys {
  static const token = 'token';
  static const refreshToken = 'refresh_token';
  static const authMessage = 'auth_message';
}

/// The signed-in session's tokens, kept in platform secure storage (Keychain
/// on iOS, EncryptedSharedPreferences on Android). The auth notifier and the
/// network interceptor depend on this store, never on the storage SDK.
class SessionTokenDatasource {
  const SessionTokenDatasource([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  Future<String?> readToken() => _storage.read(key: StorageKeys.token);

  Future<String?> readRefreshToken() => _storage.read(key: StorageKeys.refreshToken);

  /// Reads the one-off sign-in message left for the next start, and removes it.
  Future<String?> takeAuthMessage() async {
    final message = await _storage.read(key: StorageKeys.authMessage);
    if (message != null) await _storage.delete(key: StorageKeys.authMessage);
    return message;
  }

  /// Stores a new access token, and the refresh token when one is given.
  Future<void> saveTokens(String token, {String refreshToken = ''}) async {
    await _storage.write(key: StorageKeys.token, value: token);
    if (refreshToken.isNotEmpty) {
      await _storage.write(key: StorageKeys.refreshToken, value: refreshToken);
    }
  }

  Future<void> clearTokens() async {
    await _storage.delete(key: StorageKeys.token);
    await _storage.delete(key: StorageKeys.refreshToken);
  }
}

/// Injected so tests can substitute a fake.
@Riverpod(keepAlive: true)
SessionTokenDatasource sessionTokenDatasource(Ref ref) => const SessionTokenDatasource();
