import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_preferences.dart';
import 'package:ecommerce_frontend/features/push/domain/repositories/push_repository.dart';
import 'package:flutter/foundation.dart';

class PushRepositoryImpl implements PushRepository {
  PushRepositoryImpl(this._dio);

  final Dio _dio;

  /// The platform name the API expects with a token.
  @visibleForTesting
  static String get platform {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      .iOS || .macOS => 'ios',
      _ => 'android',
    };
  }

  @override
  Future<void> registerToken(String token) async {
    // A Firebase Installation ID; older builds sent FCM tokens without kind.
    await _dio.put<Object?>(
      ApiPaths.pushTokens,
      data: {'token': token, 'platform': platform, 'kind': 'fid'},
    );
  }

  @override
  Future<void> deleteToken(String token) async {
    // Device tokens contain characters such as ':' that must not split the path.
    await _dio.delete<Object?>('${ApiPaths.pushTokens}/${Uri.encodeComponent(token)}');
  }

  @override
  Future<PushPreferences> preferences() async {
    final response = await _dio.get<Object?>(ApiPaths.notificationPreferences);
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<PushPreferences> updatePreferences(PushPreferences preferences) async {
    final response = await _dio.put<Object?>(
      ApiPaths.notificationPreferences,
      data: preferences.toJson(),
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
