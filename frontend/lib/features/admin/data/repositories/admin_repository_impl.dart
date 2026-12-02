import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_user_status.dart';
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
    final response = await _dio.get<Object?>('/admin/stats');
    return apiPayload<Map<String, dynamic>>(response);
  }

  @override
  Future<PagedList<UserModel>> users({
    int page = 1,
    String search = '',
    AdminUserStatus status = AdminUserStatus.all,
  }) async {
    final response = await _dio.get<Object?>(
      '/admin/users',
      queryParameters: {
        ...listPageQuery(page, search: search),
        if (status != AdminUserStatus.all) 'status': status.apiValue,
      },
    );
    return apiPagedList(response, UserModel.fromJson);
  }

  @override
  Future<PagedList<ProductModel>> products({int page = 1, String search = ''}) async {
    final response = await _dio.get<Object?>(
      '/admin/products',
      queryParameters: listPageQuery(page, search: search),
    );
    return apiPagedList(response, ProductModel.fromJson);
  }

  @override
  Future<PagedList<OrderModel>> orders({int page = 1, String search = ''}) async {
    final response = await _dio.get<Object?>(
      '/admin/orders',
      queryParameters: listPageQuery(page, search: search),
    );
    return apiPagedList(response, OrderModel.fromJson);
  }

  @override
  Future<void> setBanned(String userId, {required bool banned}) async {
    await _dio.put<Object?>('/admin/users/$userId/ban', data: {'banned': banned});
  }

  @override
  Future<void> approveSeller(String userId) async {
    await _dio.put<Object?>('/admin/seller-applications/$userId/approve');
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await _dio.delete<Object?>('/admin/products/$productId');
  }
}
