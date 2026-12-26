import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/domain/repositories/auth_repository.dart';

/// Dio-backed implementation of [AuthRepository]. This is the only auth class
/// that knows about HTTP; everything above it works against the interface.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<UserModel> register(Map<String, dynamic> body) async {
    final response = await _dio.post<Object?>('/auth/register', data: body);
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<({String token, String refreshToken, UserModel user})> login(
    String email,
    String password, {
    String? twoFactorCode,
  }) async {
    final response = await _dio.post<Object?>(
      '/auth/login',
      data: {'email': email, 'password': password, 'two_factor_code': ?twoFactorCode},
    );
    final data = apiPayload<Map<String, dynamic>>(response);
    return (
      token: data['token'] as String,
      refreshToken: data['refresh_token'] as String? ?? '',
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  @override
  Future<UserModel> me() async {
    final response = await _dio.get<Object?>(ApiPaths.me);
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<UserModel> updateProfile(Map<String, dynamic> body) async {
    final response = await _dio.put<Object?>(ApiPaths.me, data: body);
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> applySeller(String shopName, String shopLocation, String taxPayerNumber) async {
    await _dio.post<Object?>(
      '/users/seller-apply',
      data: {
        'shop_name': shopName,
        'shop_location': shopLocation,
        'tax_payer_number': taxPayerNumber,
      },
    );
  }

  @override
  Future<({String token, String refreshToken, UserModel user})> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    final response = await _dio.put<Object?>(
      '/users/me/password',
      data: {'current_password': currentPassword, 'new_password': newPassword},
    );
    final data = apiPayload<Map<String, dynamic>>(response);
    return (
      token: data['token'] as String,
      refreshToken: data['refresh_token'] as String? ?? '',
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    await _dio.post<Object?>('/auth/password/forgot', data: {'email': email.trim()});
  }

  @override
  Future<void> resetPassword(String email, String code, String newPassword) async {
    await _dio.post<Object?>(
      '/auth/password/reset',
      data: {'email': email.trim(), 'code': code.trim(), 'new_password': newPassword},
    );
  }

  @override
  Future<void> requestEmailVerification() async {
    await _dio.post<Object?>('/users/me/email/verification');
  }

  @override
  Future<UserModel> verifyEmail(String code) async {
    final response = await _dio.post<Object?>(
      '/users/me/email/verify',
      data: {'code': code.trim()},
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> requestEmailChange(String newEmail, String password) async {
    await _dio.post<Object?>(
      '/users/me/email/change',
      data: {'new_email': newEmail.trim(), 'password': password},
    );
  }

  @override
  Future<UserModel> confirmEmailChange(String code) async {
    final response = await _dio.post<Object?>(
      '/users/me/email/change/confirm',
      data: {'code': code.trim()},
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> deleteAccount(String password) async {
    await _dio.delete<Object?>(ApiPaths.me, data: {'password': password});
  }

  @override
  Future<void> logout(String refreshToken) async {
    await _dio.post<Object?>('/auth/logout', data: {'refresh_token': refreshToken});
  }
}
