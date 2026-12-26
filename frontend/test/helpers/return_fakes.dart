import 'dart:typed_data';

import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';
import 'package:ecommerce_frontend/features/returns/domain/repositories/return_repository.dart';

ReturnRequestModel returnRequest(
  String id, {
  ReturnStatus status = .requested,
  ReturnKind kind = .refund,
  String? restockedAt,
  int photos = 0,
}) => .fromJson({
  'id': id,
  'order_id': 'order-0000$id',
  'shop_name': 'Lamp Shop',
  'customer_name': 'Ada Customer',
  'kind': kind.apiValue,
  'reason': 'damaged',
  'note': 'Cracked lid',
  'status': status.apiValue,
  'order_total_satang': 15000,
  'restocked_at': ?restockedAt,
  'photos': [
    for (int n = 1; n <= photos; n++) {'url': 'r$n.jpg', 'thumbnail_url': 'r$n-thumb.jpg'},
  ],
});

/// Records calls; each step returns the request as it was.
class FakeReturns implements ReturnRepository {
  FakeReturns(this.items);

  final List<ReturnRequestModel> items;
  final calls = <String>[];

  @override
  Future<PagedList<ReturnRequestModel>> customerReturns({int page = 1}) async =>
      PagedList(items, total: items.length);

  @override
  Future<PagedList<ReturnRequestModel>> sellerReturns({
    required bool openOnly,
    int page = 1,
  }) async {
    calls.add('list open=$openOnly');
    return PagedList(items, total: items.length);
  }

  ReturnRequestModel _record(String call, String id) {
    calls.add(call);
    return items.firstWhere((item) => item.id == id);
  }

  @override
  Future<ReturnRequestModel> request(String orderId, ReturnDraft draft) async =>
      _record('request $orderId ${draft.kind.apiValue} ${draft.reason.apiValue}', items.first.id);

  @override
  Future<ReturnRequestModel> addPhoto(String returnId, Uint8List bytes, String fileName) async =>
      _record('photo $returnId $fileName ${bytes.length}', returnId);

  @override
  Future<ReturnRequestModel> cancel(String returnId) async => _record('cancel $returnId', returnId);

  @override
  Future<ReturnRequestModel> shipBack(String returnId, ReturnParcel parcel) async =>
      _record('ship $returnId ${parcel.carrier} ${parcel.tracking}', returnId);

  @override
  Future<ReturnRequestModel> approve(String returnId, String note) async =>
      _record('approve $returnId $note', returnId);

  @override
  Future<ReturnRequestModel> reject(String returnId, String note) async =>
      _record('reject $returnId $note', returnId);

  @override
  Future<ReturnRequestModel> receive(String returnId) async =>
      _record('receive $returnId', returnId);

  @override
  Future<ReturnRequestModel> restock(String returnId) async =>
      _record('restock $returnId', returnId);

  @override
  Future<ReturnRequestModel> shipReplacement(String returnId, ReturnParcel parcel) async =>
      _record('replacement $returnId ${parcel.carrier} ${parcel.tracking}', returnId);
}
