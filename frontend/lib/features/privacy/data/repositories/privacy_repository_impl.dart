import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/privacy/domain/repositories/privacy_repository.dart';

class PrivacyRepositoryImpl implements PrivacyRepository {
  PrivacyRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<ConsentState> consents() async {
    final response = await _dio.get<Object?>(ApiPaths.consents);
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ConsentState> updateConsents({String? acceptPolicyVersion, bool? marketing}) async {
    assert(acceptPolicyVersion != null || marketing != null, 'nothing to update');
    final response = await _dio.put<Object?>(
      ApiPaths.consents,
      data: {'accept_privacy_policy_version': ?acceptPolicyVersion, 'marketing': ?marketing},
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<String> exportData() async {
    final response = await _dio.get<Object?>('/users/me/export');
    return const JsonEncoder.withIndent('  ').convert(apiPayload<Map<String, dynamic>>(response));
  }
}
