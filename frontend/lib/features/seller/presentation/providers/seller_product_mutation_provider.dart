import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/quantity_discount.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'seller_product_mutation_provider.g.dart';

class SellerProductMutationState {
  const SellerProductMutationState({
    this.operation,
    this.successSerial = 0,
    this.errorSerial = 0,
    this.error,
  });

  final String? operation;
  final int successSerial;
  final int errorSerial;
  final Object? error;

  bool isSaving(String? productId) => operation == 'save:${productId ?? 'new'}';

  bool isDeleting(String productId) => operation == 'delete:$productId';
}

@riverpod
class SellerProductMutation extends _$SellerProductMutation {
  @override
  SellerProductMutationState build() {
    ref.watch(sessionEpochProvider);
    return const SellerProductMutationState();
  }

  Future<bool> save({required String? productId, required Map<String, dynamic> body}) {
    final repository = ref.read(productRepositoryProvider);
    return _run('save:${productId ?? 'new'}', () async {
      if (productId == null) {
        await repository.create(body);
      } else {
        await repository.update(productId, body);
      }
    }, productId: productId);
  }

  Future<bool> delete(String productId) {
    final repository = ref.read(productRepositoryProvider);
    return _run('delete:$productId', () async {
      await repository.delete(productId);
    }, productId: productId);
  }

  /// Starts a hidden product from this one; its id, or null when that failed.
  Future<String?> copy(String productId, {required String name}) async {
    final repository = ref.read(productRepositoryProvider);
    String? copyId;
    final copied = await _run('copy:$productId', () async {
      copyId = (await repository.copy(productId, name: name)).id;
    });
    return copied ? copyId : null;
  }

  /// Takes the product off the shop, or puts it back.
  Future<bool> setHidden(String productId, {required bool hidden}) {
    final repository = ref.read(productRepositoryProvider);
    return _run(
      'hide:$productId',
      () => repository.setHidden(productId, hidden: hidden),
      productId: productId,
    );
  }

  /// Hides or shows several products, or moves them to [category]; how many
  /// changed, or null when that failed.
  Future<int?> changeMany(List<String> productIds, {bool? hidden, String? category}) async {
    final repository = ref.read(productRepositoryProvider);
    int? changed;
    final saved = await _run('change-many', () async {
      changed = await repository.changeMany(productIds, hidden: hidden, category: category);
    });
    return saved ? changed : null;
  }

  /// Changes the discount for buying several units; null removes it.
  Future<bool> setQuantityDiscount(String productId, QuantityDiscount? discount) {
    final repository = ref.read(productRepositoryProvider);
    return _run(
      'quantity-discount:$productId',
      () => repository.setQuantityDiscount(productId, discount),
      productId: productId,
    );
  }

  /// Keeps the product off the shop until [publishAt].
  Future<bool> schedule(String productId, DateTime publishAt) {
    final repository = ref.read(productRepositoryProvider);
    return _run(
      'schedule:$productId',
      () => repository.schedule(productId, publishAt),
      productId: productId,
    );
  }

  Future<bool> _run(String operation, AsyncCallback action, {String? productId}) async {
    if (state.operation != null) return false;
    final sessionEpoch = ref.read(sessionEpochProvider);
    state = SellerProductMutationState(
      operation: operation,
      successSerial: state.successSerial,
      errorSerial: state.errorSerial,
    );
    try {
      await action();
      if (!ref.mounted) return false;
      if (ref.read(sessionEpochProvider) != sessionEpoch) return false;
      _invalidateProductCaches(productId);
      state = SellerProductMutationState(
        successSerial: state.successSerial + 1,
        errorSerial: state.errorSerial,
      );
      return true;
    } catch (error) {
      if (!ref.mounted) return false;
      if (ref.read(sessionEpochProvider) != sessionEpoch) return false;
      state = SellerProductMutationState(
        successSerial: state.successSerial,
        errorSerial: state.errorSerial + 1,
        error: error,
      );
      return false;
    }
  }

  void _invalidateProductCaches(String? productId) {
    ref.invalidate(sellerStatsProvider);
    ref.invalidate(sellerAnalyticsProvider);
    ref.invalidate(sellerProductsProvider);
    ref.invalidate(productsProvider);
    if (productId != null) {
      ref
        ..invalidate(productDetailProvider(productId))
        ..invalidate(ownProductProvider(productId));
    }
  }
}
