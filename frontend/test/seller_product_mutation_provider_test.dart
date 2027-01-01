import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/quantity_discount.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/product_repository.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_analytics_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/paged_fakes.dart';

void main() {
  test('seller product save owns create and update mutations', () async {
    final repository = _FakeProductRepository();
    final container = ProviderContainer(
      overrides: [
        productRepositoryProvider.overrideWithValue(repository),
        sellerStatsProvider.overrideWith((ref) async => const {}),
        sellerAnalyticsProvider.overrideWith((ref) async => _emptyAnalytics),
        sellerProductsProvider.overrideWith(() => FixedSellerProducts(const [])),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      sellerProductMutationProvider,
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);

    final createSucceeded = await container
        .read(sellerProductMutationProvider.notifier)
        .save(productId: null, body: const {'name': 'New product'});
    final updateSucceeded = await container
        .read(sellerProductMutationProvider.notifier)
        .save(productId: 'product-1', body: const {'name': 'Updated product'});

    expect(createSucceeded, isTrue);
    expect(updateSucceeded, isTrue);
    expect(repository.createdName, 'New product');
    expect(repository.updatedId, 'product-1');
    expect(repository.updatedName, 'Updated product');
    expect(container.read(sellerProductMutationProvider).successSerial, 2);

    final hidden = await container
        .read(sellerProductMutationProvider.notifier)
        .setHidden('product-1', hidden: true);
    expect(hidden, isTrue);
    expect(repository.hidden, isTrue);

    final changed = await container.read(sellerProductMutationProvider.notifier).changeMany([
      'product-1',
      'product-2',
    ], category: 'Books');
    expect(changed, 2);
    final (ids, manyHidden, category) = repository.changedMany!;
    expect(ids, ['product-1', 'product-2']);
    expect(manyHidden, isNull);
    expect(category, 'Books');

    final copyId = await container
        .read(sellerProductMutationProvider.notifier)
        .copy('product-1', name: 'Mug (copy)');
    expect(copyId, 'product-1-copy');
    expect(repository.copiedName, 'Mug (copy)');
  });

  test('seller product delete exposes failure without false success', () async {
    final repository = _FakeProductRepository(failDelete: true);
    final container = ProviderContainer(
      overrides: [
        productRepositoryProvider.overrideWithValue(repository),
        sellerStatsProvider.overrideWith((ref) async => const {}),
        sellerAnalyticsProvider.overrideWith((ref) async => _emptyAnalytics),
        sellerProductsProvider.overrideWith(() => FixedSellerProducts(const [])),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      sellerProductMutationProvider,
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(subscription.close);

    final succeeded = await container
        .read(sellerProductMutationProvider.notifier)
        .delete('product-1');

    final state = container.read(sellerProductMutationProvider);
    expect(succeeded, isFalse);
    expect(state.successSerial, 0);
    expect(state.errorSerial, 1);
    expect(state.error, isA<StateError>());
  });
}

const _emptyAnalytics = SellerAnalyticsModel(
  from: null,
  to: null,
  totalProducts: 0,
  lowStockProducts: 0,
  paidOrders: 0,
  unitsSold: 0,
  revenueSatang: 0,
  averageOrderSatang: 0,
  daily: [],
  topProducts: [],
);

class _FakeProductRepository implements ProductRepository {
  _FakeProductRepository({this.failDelete = false});

  final bool failDelete;
  String? createdName;
  String? updatedId;
  String? updatedName;

  static const product = ProductModel(
    id: 'product-1',
    sellerId: 'seller-1',
    sellerName: 'Seller',
    name: 'Product',
    description: 'Product description',
    price: 100,
    stock: 2,
    category: 'Food',
    images: ['image'],
  );

  @override
  Future<ProductModel> create(Map<String, dynamic> body) async {
    createdName = body['name'] as String?;
    return product;
  }

  @override
  Future<void> delete(String id) async {
    if (failDelete) throw StateError('Delete failed');
  }

  @override
  Future<ProductModel> detail(String id) async => product;

  @override
  Future<ProductPageModel> list({
    String? category,
    String? search,
    String? sort,
    double? minPrice,
    double? maxPrice,
    int? minRating,
    int? page,
    int? limit,
  }) async {
    return const ProductPageModel(items: [product], meta: .empty);
  }

  @override
  Future<ProductModel> update(String id, Map<String, dynamic> body) async {
    updatedId = id;
    updatedName = body['name'] as String?;
    return product;
  }

  bool? hidden;

  @override
  Future<ProductModel> own(String id) async => product;

  String? copiedName;

  @override
  Future<ProductModel> copy(String id, {required String name}) async {
    copiedName = name;
    return .fromJson({'id': '$id-copy', 'name': name});
  }

  (List<String>, bool?, String?)? changedMany;

  @override
  Future<int> changeMany(List<String> ids, {bool? hidden, String? category}) async {
    changedMany = (ids, hidden, category);
    return ids.length;
  }

  @override
  Future<void> setHidden(String id, {required bool hidden}) async => this.hidden = hidden;

  DateTime? scheduled;

  @override
  Future<void> setQuantityDiscount(String id, QuantityDiscount? discount) async {}

  @override
  Future<void> schedule(String id, DateTime publishAt) async => scheduled = publishAt;
}
