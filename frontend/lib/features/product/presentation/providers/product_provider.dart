import 'dart:async';

import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/features/product/data/repositories/product_repository_impl.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/product_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'product_provider.g.dart';

@Riverpod(keepAlive: true)
ProductRepository productRepository(Ref ref) => ProductRepositoryImpl(ref.read(dioProvider));

@riverpod
class Category extends _$Category {
  @override
  String build() => 'All';

  void set(String value) => state = value;
}

@riverpod
class Search extends _$Search {
  @override
  String build() => '';

  void set(String value) => state = value;
}

/// The catalog sort. "relevance" ranks a search by where its words appear;
/// with no search the server lists the newest first.
@riverpod
class ProductSort extends _$ProductSort {
  @override
  String build() => 'relevance';

  void set(String value) => state = value;
}

@riverpod
class ProductMinPrice extends _$ProductMinPrice {
  @override
  double? build() => null;

  void set(double? value) => state = value;
}

@riverpod
class ProductMaxPrice extends _$ProductMaxPrice {
  @override
  double? build() => null;

  void set(double? value) => state = value;
}

@riverpod
class ProductPage extends _$ProductPage {
  @override
  int build() => 1;

  void set(int value) => state = value;
}

@riverpod
Future<ProductPageModel> products(Ref ref) {
  final repo = ref.read(productRepositoryProvider);
  return repo.list(
    category: ref.watch(categoryProvider),
    search: ref.watch(searchProvider),
    sort: ref.watch(productSortProvider),
    minPrice: ref.watch(productMinPriceProvider),
    maxPrice: ref.watch(productMaxPriceProvider),
    page: ref.watch(productPageProvider),
  );
}

@riverpod
Future<ProductModel> productDetail(Ref ref, String id) async {
  final product = await ref.read(productRepositoryProvider).detail(id);
  unawaited(
    AnalyticsLog.event(
      'view_item',
      parameters: {
        'item_id': product.id,
        'item_category': product.category,
        'currency': 'THB',
        'value': product.price,
      },
    ),
  );
  return product;
}
