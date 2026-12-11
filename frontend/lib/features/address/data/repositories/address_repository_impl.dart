import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/address/domain/entities/address_model.dart';
import 'package:ecommerce_frontend/features/address/domain/repositories/address_repository.dart';

class AddressRepositoryImpl implements AddressRepository {
  AddressRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<AddressModel>> list() async {
    return _book(await _dio.get<Object?>(ApiPaths.addresses));
  }

  @override
  Future<AddressModel> create(AddressDraft draft) async {
    final response = await _dio.post<Object?>(ApiPaths.addresses, data: draft.toJson());
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<AddressModel> update(String id, AddressDraft draft) async {
    final response = await _dio.put<Object?>('${ApiPaths.addresses}/$id', data: draft.toJson());
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<List<AddressModel>> delete(String id) async {
    return _book(await _dio.delete<Object?>('${ApiPaths.addresses}/$id'));
  }

  @override
  Future<List<AddressModel>> setDefault(String id) async {
    return _book(await _dio.put<Object?>('${ApiPaths.addresses}/$id/default'));
  }

  List<AddressModel> _book(Response<Object?> response) {
    final data = apiPayload<List<Object?>?>(response) ?? const [];
    return data.map((item) => AddressModel.fromJson(.from(item! as Map))).toList(growable: false);
  }
}
