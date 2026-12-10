import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_preferences.dart';
import 'package:ecommerce_frontend/features/push/domain/repositories/push_repository.dart';
import 'package:flutter/foundation.dart';

class PushRepositoryImpl implements PushRepository {
  PushRepositoryImpl(this._dio);

  final Dio _dio;

  static const _tokensPath = '/users/me/push-tokens';
  static const _preferencesPath = '/users/me/notification-preferences';

  /// The platform name the API expects with a token.
  @visibleForTesting
  static String get platform {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => 'ios',
      _ => 'android',
    };
  }

  @override
  Future<void> registerToken(String token) async {
    // A Firebase Installation ID; older builds sent FCM tokens without kind.
    await _dio.put<Object?>(
      _tokensPath,
      data: {'token': token, 'platform': platform, 'kind': 'fid'},
    );
  }

  @override
  Future<void> deleteToken(String token) async {
    // Device tokens contain characters such as ':' that must not split the path.
    await _dio.delete<Object?>('$_tokensPath/${Uri.encodeComponent(token)}');
  }

  @override
  Future<PushPreferences> preferences() async {
    final response = await _dio.get<Object?>(_preferencesPath);
    return PushPreferences.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<PushPreferences> updatePreferences(PushPreferences preferences) async {
    final response = await _dio.put<Object?>(_preferencesPath, data: preferences.toJson());
    return PushPreferences.fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
