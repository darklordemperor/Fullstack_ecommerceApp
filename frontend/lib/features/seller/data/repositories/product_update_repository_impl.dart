import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/product_update.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/product_update_repository.dart';

/// Dio-backed implementation of [ProductUpdateRepository].
class ProductUpdateRepositoryImpl implements ProductUpdateRepository {
  ProductUpdateRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<Uint8List> download() async {
    final response = await _dio.get<List<int>>(
      '/seller/products/export',
      options: Options(responseType: .bytes),
    );
    return .fromList(response.data ?? const []);
  }

  @override
  Future<ProductUpdateResult> send(String csv, {required bool checkOnly}) async {
    final response = await _dio.post<Object?>(
      '/seller/products/update-file',
      data: {'csv': csv, 'dry_run': checkOnly},
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
