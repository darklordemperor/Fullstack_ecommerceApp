import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';
import 'package:ecommerce_frontend/features/returns/domain/repositories/return_repository.dart';

/// Dio-backed implementation of [ReturnRepository].
class ReturnRepositoryImpl implements ReturnRepository {
  ReturnRepositoryImpl(this._dio);

  final Dio _dio;

  ReturnRequestModel _one(Response<Object?> response) =>
      .fromJson(apiPayload<Map<String, dynamic>>(response));

  @override
  Future<ReturnRequestModel> request(String orderId, ReturnDraft draft) async => _one(
    await _dio.post<Object?>(
      '/orders/$orderId/returns',
      data: {
        'kind': draft.kind.apiValue,
        'reason': draft.reason.apiValue,
        'note': draft.note.trim(),
        if (draft.items.isNotEmpty) 'items': [for (final item in draft.items) item.toJson()],
      },
    ),
  );

  @override
  Future<PagedList<ReturnRequestModel>> customerReturns({int page = 1}) async => apiPagedList(
    await _dio.get<Object?>('/returns', queryParameters: listPageQuery(page)),
    ReturnRequestModel.fromJson,
  );

  @override
  Future<PagedList<ReturnRequestModel>> sellerReturns({
    required bool openOnly,
    int page = 1,
  }) async => apiPagedList(
    await _dio.get<Object?>(
      '/seller/returns',
      queryParameters: {...listPageQuery(page), if (openOnly) 'status': 'open'},
    ),
    ReturnRequestModel.fromJson,
  );

  @override
  Future<ReturnRequestModel> addPhoto(String returnId, Uint8List bytes, String fileName) async =>
      _one(
        await _dio.post<Object?>(
          '/returns/$returnId/photos',
          data: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: fileName)}),
        ),
      );

  @override
  Future<ReturnRequestModel> cancel(String returnId) async =>
      _one(await _dio.post<Object?>('/returns/$returnId/cancel'));

  @override
  Future<ReturnRequestModel> shipBack(String returnId, ReturnParcel parcel) async => _one(
    await _dio.post<Object?>(
      '/returns/$returnId/shipped',
      data: {'carrier': parcel.carrier.trim(), 'tracking': parcel.tracking.trim()},
    ),
  );

  @override
  Future<ReturnRequestModel> approve(String returnId, String note) async => _one(
    await _dio.post<Object?>('/seller/returns/$returnId/approve', data: {'note': note.trim()}),
  );

  @override
  Future<ReturnRequestModel> reject(String returnId, String note) async => _one(
    await _dio.post<Object?>('/seller/returns/$returnId/reject', data: {'note': note.trim()}),
  );

  @override
  Future<ReturnRequestModel> receive(String returnId) async =>
      _one(await _dio.post<Object?>('/seller/returns/$returnId/received'));

  @override
  Future<ReturnRequestModel> shipReplacement(String returnId, ReturnParcel parcel) async => _one(
    await _dio.post<Object?>(
      '/seller/returns/$returnId/replacement',
      data: {'carrier': parcel.carrier.trim(), 'tracking': parcel.tracking.trim()},
    ),
  );

  @override
  Future<ReturnRequestModel> restock(String returnId) async =>
      _one(await _dio.post<Object?>('/seller/returns/$returnId/restock'));
}
