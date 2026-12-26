import 'dart:typed_data';

import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/returns/data/repositories/return_repository_impl.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';
import 'package:ecommerce_frontend/features/returns/domain/repositories/return_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'return_provider.g.dart';

@Riverpod(keepAlive: true)
ReturnRepository returnRepository(Ref ref) => ReturnRepositoryImpl(ref.read(dioProvider));

/// The customer's returns, newest first.
@riverpod
class CustomerReturns extends _$CustomerReturns with PagedListNotifierMixin<ReturnRequestModel> {
  @override
  Future<PagedList<ReturnRequestModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(returnRepositoryProvider);
    return firstPage();
  }

  @override
  Future<PagedList<ReturnRequestModel>> fetchPage(int page) =>
      ref.read(returnRepositoryProvider).customerReturns(page: page);

  @override
  Object keyOf(ReturnRequestModel item) => item.id;
}

/// Which of the shop's returns to list.
enum ReturnQueue { open, all }

/// The shop's returns: the open ones (oldest first) or every one.
@riverpod
class SellerReturns extends _$SellerReturns with PagedListNotifierMixin<ReturnRequestModel> {
  @override
  Future<PagedList<ReturnRequestModel>> build(ReturnQueue queue) {
    ref
      ..watch(sessionEpochProvider)
      ..watch(returnRepositoryProvider);
    return firstPage();
  }

  @override
  Future<PagedList<ReturnRequestModel>> fetchPage(int page) =>
      ref.read(returnRepositoryProvider).sellerReturns(openOnly: queue == .open, page: page);

  @override
  Object keyOf(ReturnRequestModel item) => item.id;
}

/// The steps of a return, for the message each one shows.
enum ReturnAction {
  requested,
  photoAdded,
  cancelled,
  shippedBack,
  approved,
  rejected,
  received,
  replacementShipped,
  restocked,
}

/// The running return step and the serials screens listen to.
class ReturnActionState {
  const ReturnActionState({
    this.runningId,
    this.doneSerial = 0,
    this.lastAction,
    this.errorSerial = 0,
    this.error,
  });

  /// The order or return a step is running for.
  final String? runningId;
  final int doneSerial;
  final ReturnAction? lastAction;
  final int errorSerial;
  final Object? error;
}

/// Runs return steps one at a time and refreshes both lists after each.
@Riverpod(keepAlive: true)
class ReturnActions extends _$ReturnActions {
  @override
  ReturnActionState build() {
    ref.watch(sessionEpochProvider);
    return const ReturnActionState();
  }

  Future<bool> request(String orderId, ReturnDraft draft) =>
      _run(orderId, .requested, (returns) => returns.request(orderId, draft));

  Future<bool> addPhoto(String returnId, Uint8List bytes, String fileName) =>
      _run(returnId, .photoAdded, (returns) => returns.addPhoto(returnId, bytes, fileName));

  Future<bool> cancel(String returnId) =>
      _run(returnId, .cancelled, (returns) => returns.cancel(returnId));

  Future<bool> shipBack(String returnId, ReturnParcel parcel) =>
      _run(returnId, .shippedBack, (returns) => returns.shipBack(returnId, parcel));

  Future<bool> approve(String returnId, String note) =>
      _run(returnId, .approved, (returns) => returns.approve(returnId, note));

  Future<bool> reject(String returnId, String note) =>
      _run(returnId, .rejected, (returns) => returns.reject(returnId, note));

  Future<bool> receive(String returnId) =>
      _run(returnId, .received, (returns) => returns.receive(returnId));

  Future<bool> shipReplacement(String returnId, ReturnParcel parcel) =>
      _run(returnId, .replacementShipped, (returns) => returns.shipReplacement(returnId, parcel));

  Future<bool> restock(String returnId) =>
      _run(returnId, .restocked, (returns) => returns.restock(returnId));

  Future<bool> _run(
    String id,
    ReturnAction action,
    Future<ReturnRequestModel> Function(ReturnRepository returns) step,
  ) async {
    if (state.runningId != null) return false;
    state = ReturnActionState(
      runningId: id,
      doneSerial: state.doneSerial,
      lastAction: state.lastAction,
      errorSerial: state.errorSerial,
    );
    try {
      await step(ref.read(returnRepositoryProvider));
      if (!ref.mounted) return true;
      state = ReturnActionState(
        doneSerial: state.doneSerial + 1,
        lastAction: action,
        errorSerial: state.errorSerial,
      );
      ref
        ..invalidate(customerReturnsProvider)
        ..invalidate(sellerReturnsProvider);
      return true;
    } catch (error) {
      if (!ref.mounted) return false;
      state = ReturnActionState(
        doneSerial: state.doneSerial,
        lastAction: state.lastAction,
        errorSerial: state.errorSerial + 1,
        error: error,
      );
      return false;
    }
  }
}
