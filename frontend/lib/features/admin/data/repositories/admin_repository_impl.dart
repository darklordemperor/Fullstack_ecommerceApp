import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/admin/domain/repositories/admin_repository.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

/// Dio-backed implementation of [AdminRepository].
class AdminRepositoryImpl implements AdminRepository {
  AdminRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<Map<String, dynamic>> stats() async {
    final response = await _dio.get<dynamic>('/admin/stats');
    return apiPayload<Map<String, dynamic>>(response);
  }

  @override
  Future<List<UserModel>> users() async {
    final response = await _dio.get<dynamic>('/admin/users');
    final data = apiPayload<List<dynamic>?>(response) ?? const <dynamic>[];
    return data.map((e) => UserModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  @override
  Future<List<ProductModel>> products() async {
    final response = await _dio.get<dynamic>('/admin/products');
    final data = apiPayload<List<dynamic>?>(response) ?? const <dynamic>[];
    return data.map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  @override
  Future<List<OrderModel>> orders() async {
    final response = await _dio.get<dynamic>('/admin/orders');
    final data = apiPayload<List<dynamic>?>(response) ?? const <dynamic>[];
    return data
        .map(
          (item) => OrderModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> setBanned(String userId, {required bool banned}) async {
    await _dio.put<dynamic>('/admin/users/$userId/ban', data: {'banned': banned});
  }

  @override
  Future<void> approveSeller(String userId) async {
    await _dio.put<dynamic>('/admin/seller-applications/$userId/approve');
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await _dio.delete<dynamic>('/admin/products/$productId');
  }
}
