import 'dart:async';

import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/network/last_answers.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/features/product/data/repositories/product_repository_impl.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/catalog_sort.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/product_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'product_provider.g.dart';

@Riverpod(keepAlive: true)
ProductRepository productRepository(Ref ref) => ProductRepositoryImpl(ref.read(dioProvider));

/// The catalog category filter; null shows every category.
@riverpod
class Category extends _$Category {
  @override
  String? build() => null;

  void set(String? value) => state = value;
}

@riverpod
class Search extends _$Search {
  @override
  String build() => '';

  void set(String value) => state = value;
}

/// The catalog sort.
@riverpod
class ProductSort extends _$ProductSort {
  @override
  CatalogSort build() => .relevance;

  void set(CatalogSort value) => state = value;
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

/// Lowest average rating to list; null lists unrated products too.
@riverpod
class ProductMinRating extends _$ProductMinRating {
  @override
  int? build() => null;

  void set(int? value) => state = value;
}

@riverpod
class ProductPage extends _$ProductPage {
  @override
  int build() => 1;

  void set(int value) => state = value;
}

@riverpod
Future<ProductPageModel> products(Ref ref) {
  ref.watch(reconnectEpochProvider);
  final repo = ref.read(productRepositoryProvider);
  return repo.list(
    category: ref.watch(categoryProvider),
    search: ref.watch(searchProvider),
    sort: ref.watch(productSortProvider).apiValue,
    minPrice: ref.watch(productMinPriceProvider),
    maxPrice: ref.watch(productMaxPriceProvider),
    minRating: ref.watch(productMinRatingProvider),
    page: ref.watch(productPageProvider),
  );
}

/// The catalog's opening page as last seen: shown while the new one loads.
@riverpod
Future<ProductPageModel?> lastCatalog(Ref ref) => ref
    .read(lastAnswersProvider)
    .read(
      ApiPaths.products,
      ProductPageModel.fromJson,
      query: ProductRepositoryImpl.pageQuery(sort: CatalogSort.relevance.apiValue),
    );

@riverpod
Future<ProductModel> productDetail(Ref ref, String id) async {
  ref.watch(reconnectEpochProvider);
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
