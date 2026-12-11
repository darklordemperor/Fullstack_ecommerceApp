import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/flash_sale/data/repositories/flash_sale_repository_impl.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/entities/flash_sale_model.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/repositories/flash_sale_repository.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'flash_sale_provider.g.dart';

@Riverpod(keepAlive: true)
FlashSaleRepository flashSaleRepository(Ref ref) => FlashSaleRepositoryImpl(ref.read(dioProvider));

/// Products on flash sale now, the sale ending soonest first.
@riverpod
Future<List<ProductModel>> activeFlashSales(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(flashSaleRepositoryProvider).activeProducts();
}

/// The seller's sales, a page at a time, newest start first.
@riverpod
class SellerFlashSales extends _$SellerFlashSales with PagedListNotifierMixin<FlashSaleModel> {
  @override
  Future<PagedList<FlashSaleModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(flashSaleRepositoryProvider);
    return firstPage();
  }

  @override
  Future<PagedList<FlashSaleModel>> fetchPage(int page) =>
      ref.read(flashSaleRepositoryProvider).sellerSales(page: page);

  @override
  Object keyOf(FlashSaleModel item) => item.id;
}

/// The running create or cancel and the serials screens listen to.
class FlashSaleEditorState {
  const FlashSaleEditorState({
    this.running = false,
    this.createdSerial = 0,
    this.cancelledSerial = 0,
    this.errorSerial = 0,
    this.error,
  });

  final bool running;
  final int createdSerial;
  final int cancelledSerial;
  final int errorSerial;
  final Object? error;
}

@Riverpod(keepAlive: true)
class FlashSaleEditor extends _$FlashSaleEditor {
  @override
  FlashSaleEditorState build() {
    ref.watch(sessionEpochProvider);
    return const FlashSaleEditorState();
  }

  Future<void> create(FlashSaleDraft draft) =>
      _run(() => ref.read(flashSaleRepositoryProvider).create(draft), created: true);

  Future<void> cancel(String saleId) =>
      _run(() => ref.read(flashSaleRepositoryProvider).cancel(saleId), created: false);

  Future<void> _run(Future<FlashSaleModel> Function() action, {required bool created}) async {
    if (state.running) return;
    state = FlashSaleEditorState(
      running: true,
      createdSerial: state.createdSerial,
      cancelledSerial: state.cancelledSerial,
      errorSerial: state.errorSerial,
    );
    try {
      await action();
      if (!ref.mounted) return;
      // Sale prices show on the seller's products and the shopper rail.
      ref
        ..invalidate(sellerFlashSalesProvider)
        ..invalidate(activeFlashSalesProvider)
        ..invalidate(sellerProductsProvider);
      state = FlashSaleEditorState(
        createdSerial: state.createdSerial + (created ? 1 : 0),
        cancelledSerial: state.cancelledSerial + (created ? 0 : 1),
        errorSerial: state.errorSerial,
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = FlashSaleEditorState(
        createdSerial: state.createdSerial,
        cancelledSerial: state.cancelledSerial,
        errorSerial: state.errorSerial + 1,
        error: error,
      );
    }
  }
}
