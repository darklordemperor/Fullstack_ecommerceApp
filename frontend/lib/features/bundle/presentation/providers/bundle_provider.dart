import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/bundle/data/repositories/bundle_repository_impl.dart';
import 'package:ecommerce_frontend/features/bundle/domain/entities/bundle_models.dart';
import 'package:ecommerce_frontend/features/bundle/domain/repositories/bundle_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bundle_provider.g.dart';

@riverpod
BundleRepository bundleRepository(Ref ref) => BundleRepositoryImpl(ref.watch(dioProvider));

/// The bundles with a product that can be bought now.
@riverpod
Future<List<BundleOfferModel>> productBundles(Ref ref, String productId) =>
    ref.watch(bundleRepositoryProvider).ofProduct(productId);

/// What the signed-in seller sells together.
@riverpod
class MyBundles extends _$MyBundles {
  @override
  Future<List<SellerBundleModel>> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(bundleRepositoryProvider).mine();
  }

  Future<void> create({
    required String name,
    required List<String> productIds,
    required int discountPercent,
  }) async {
    final created = await ref
        .read(bundleRepositoryProvider)
        .create(name: name, productIds: productIds, discountPercent: discountPercent);
    if (!ref.mounted) return;
    state = AsyncData([created, ...?state.value]);
    ref.invalidate(productBundlesProvider);
  }

  Future<void> remove(String id) async {
    await ref.read(bundleRepositoryProvider).remove(id);
    if (!ref.mounted) return;
    state = AsyncData([
      for (final bundle in state.value ?? const <SellerBundleModel>[])
        if (bundle.id != id) bundle,
    ]);
    ref.invalidate(productBundlesProvider);
  }
}
