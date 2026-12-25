import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_staff.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/shop_staff_repository.dart';

/// Dio-backed implementation of [ShopStaffRepository].
class ShopStaffRepositoryImpl implements ShopStaffRepository {
  const ShopStaffRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<ShopStaffMember>> staff() async {
    final response = await _dio.get<Object?>('/seller/staff');
    return apiPayload<List<dynamic>>(response)
        .map((item) => ShopStaffMember.fromJson(.from(item as Map<dynamic, dynamic>)))
        .toList();
  }

  @override
  Future<void> invite(String email, Set<StaffPermission> permissions) => _dio.post<Object?>(
    '/seller/staff',
    data: {'email': email, 'permissions': _names(permissions)},
  );

  @override
  Future<void> setPermissions(String id, Set<StaffPermission> permissions) =>
      _dio.put<Object?>('/seller/staff/$id', data: {'permissions': _names(permissions)});

  @override
  Future<void> remove(String id) => _dio.delete<Object?>('/seller/staff/$id');

  @override
  Future<PagedList<StaffActivity>> activity({int page = 1}) async {
    final response = await _dio.get<Object?>(
      '/seller/staff-activity',
      queryParameters: {'page': page},
    );
    return apiPagedList(response, StaffActivity.fromJson);
  }

  @override
  Future<ShopWork> myWork() async {
    final response = await _dio.get<Object?>('/users/me/shop-staff');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> accept(String id) => _dio.post<Object?>('/users/me/shop-staff/$id/accept');

  @override
  Future<void> leave(String id) => _dio.delete<Object?>('/users/me/shop-staff/$id');

  static List<String> _names(Set<StaffPermission> permissions) => [
    for (final permission in permissions) permission.name,
  ];
}
