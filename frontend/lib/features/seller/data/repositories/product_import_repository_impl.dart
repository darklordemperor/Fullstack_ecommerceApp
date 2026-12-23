import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/product_import.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/product_import_repository.dart';

/// Dio-backed implementation of [ProductImportRepository].
class ProductImportRepositoryImpl implements ProductImportRepository {
  ProductImportRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<ProductImportResult> send(String csv, {required bool checkOnly}) async {
    final response = await _dio.post<Object?>(
      '/seller/products/import',
      data: {'csv': csv, 'dry_run': checkOnly},
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
