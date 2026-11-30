import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/privacy/domain/repositories/privacy_repository.dart';

class PrivacyRepositoryImpl implements PrivacyRepository {
  PrivacyRepositoryImpl(this._dio);

  final Dio _dio;

  static const _consentsPath = '/users/me/consents';

  @override
  Future<ConsentState> consents() async {
    final response = await _dio.get<Object?>(_consentsPath);
    return ConsentState.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ConsentState> updateConsents({String? acceptPolicyVersion, bool? marketing}) async {
    assert(acceptPolicyVersion != null || marketing != null, 'nothing to update');
    final response = await _dio.put<Object?>(
      _consentsPath,
      data: {
        if (acceptPolicyVersion != null) 'accept_privacy_policy_version': acceptPolicyVersion,
        if (marketing != null) 'marketing': marketing,
      },
    );
    return ConsentState.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<String> exportData() async {
    final response = await _dio.get<Object?>('/users/me/export');
    return const JsonEncoder.withIndent('  ').convert(apiPayload<Map<String, dynamic>>(response));
  }
}
