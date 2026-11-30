import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/address/domain/entities/address_model.dart';
import 'package:ecommerce_frontend/features/address/domain/repositories/address_repository.dart';

class AddressRepositoryImpl implements AddressRepository {
  AddressRepositoryImpl(this._dio);

  final Dio _dio;

  static const _path = '/users/me/addresses';

  @override
  Future<List<AddressModel>> list() async {
    return _book(await _dio.get<Object?>(_path));
  }

  @override
  Future<AddressModel> create(AddressDraft draft) async {
    final response = await _dio.post<Object?>(_path, data: draft.toJson());
    return AddressModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<AddressModel> update(String id, AddressDraft draft) async {
    final response = await _dio.put<Object?>('$_path/$id', data: draft.toJson());
    return AddressModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<List<AddressModel>> delete(String id) async {
    return _book(await _dio.delete<Object?>('$_path/$id'));
  }

  @override
  Future<List<AddressModel>> setDefault(String id) async {
    return _book(await _dio.put<Object?>('$_path/$id/default'));
  }

  List<AddressModel> _book(Response<Object?> response) {
    final data = apiPayload<List<Object?>?>(response) ?? const [];
    return data
        .map((item) => AddressModel.fromJson(Map<String, dynamic>.from(item! as Map)))
        .toList(growable: false);
  }
}
