import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/signed_in_device.dart';
import 'package:ecommerce_frontend/features/auth/domain/repositories/signed_in_device_repository.dart';

/// Dio-backed implementation of [SignedInDeviceRepository].
class SignedInDeviceRepositoryImpl implements SignedInDeviceRepository {
  SignedInDeviceRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<SignedInDevice>> devices() async {
    final response = await _dio.get<Object?>('/users/me/sessions');
    return [
      for (final device in apiPayload<List<dynamic>>(response))
        .fromJson(device as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> signOut(String id) => _dio.delete<Object?>('/users/me/sessions/$id');

  @override
  Future<void> signOutOthers() => _dio.delete<Object?>('/users/me/sessions');
}
