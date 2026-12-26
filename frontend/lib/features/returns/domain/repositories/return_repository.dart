import 'dart:typed_data';

import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';

/// Domain contract for returns and exchanges.
abstract interface class ReturnRepository {
  Future<ReturnRequestModel> request(String orderId, ReturnDraft draft);

  /// The customer's returns, newest first.
  Future<PagedList<ReturnRequestModel>> customerReturns({int page = 1});

  /// The shop's returns: the open ones, oldest first, or every one.
  Future<PagedList<ReturnRequestModel>> sellerReturns({required bool openOnly, int page = 1});

  /// Shows the shop what is wrong, until it decides; at most
  /// [ReturnLimits.maxPhotos] per return.
  Future<ReturnRequestModel> addPhoto(String returnId, Uint8List bytes, String fileName);

  Future<ReturnRequestModel> cancel(String returnId);

  Future<ReturnRequestModel> shipBack(String returnId, ReturnParcel parcel);

  /// [note] holds the return instructions.
  Future<ReturnRequestModel> approve(String returnId, String note);

  /// [note] is the reason the customer sees.
  Future<ReturnRequestModel> reject(String returnId, String note);

  Future<ReturnRequestModel> receive(String returnId);

  Future<ReturnRequestModel> shipReplacement(String returnId, ReturnParcel parcel);

  /// Puts a received refund return's items back into stock (once).
  Future<ReturnRequestModel> restock(String returnId);
}
