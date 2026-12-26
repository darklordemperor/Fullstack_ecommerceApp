// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(productRepository)
final productRepositoryProvider = ProductRepositoryProvider._();

final class ProductRepositoryProvider
    extends
        $FunctionalProvider<
          ProductRepository,
          ProductRepository,
          ProductRepository
        >
    with $Provider<ProductRepository> {
  ProductRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productRepositoryHash();

  @$internal
  @override
  $ProviderElement<ProductRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ProductRepository create(Ref ref) {
    return productRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProductRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProductRepository>(value),
    );
  }
}

String _$productRepositoryHash() => r'dc5a488c02d7cff7e6b3e078ab873513cf7d25b9';

/// The catalog category filter; null shows every category.

@ProviderFor(Category)
final categoryProvider = CategoryProvider._();

/// The catalog category filter; null shows every category.
final class CategoryProvider extends $NotifierProvider<Category, String?> {
  /// The catalog category filter; null shows every category.
  CategoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'categoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$categoryHash();

  @$internal
  @override
  Category create() => Category();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$categoryHash() => r'63e9d34bffa14c37d0faa3e8f569576ede352ca7';

/// The catalog category filter; null shows every category.

abstract class _$Category extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(Search)
final searchProvider = SearchProvider._();

final class SearchProvider extends $NotifierProvider<Search, String> {
  SearchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchHash();

  @$internal
  @override
  Search create() => Search();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$searchHash() => r'82bb73b08225acaa907acee8f60140278a08b1ba';

abstract class _$Search extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The catalog sort.

@ProviderFor(ProductSort)
final productSortProvider = ProductSortProvider._();

/// The catalog sort.
final class ProductSortProvider
    extends $NotifierProvider<ProductSort, CatalogSort> {
  /// The catalog sort.
  ProductSortProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productSortProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productSortHash();

  @$internal
  @override
  ProductSort create() => ProductSort();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CatalogSort value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CatalogSort>(value),
    );
  }
}

String _$productSortHash() => r'd89a9b2c310e060627d44f8a6f4f1d637d1e485e';

/// The catalog sort.

abstract class _$ProductSort extends $Notifier<CatalogSort> {
  CatalogSort build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CatalogSort, CatalogSort>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CatalogSort, CatalogSort>,
              CatalogSort,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(ProductMinPrice)
final productMinPriceProvider = ProductMinPriceProvider._();

final class ProductMinPriceProvider
    extends $NotifierProvider<ProductMinPrice, double?> {
  ProductMinPriceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productMinPriceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productMinPriceHash();

  @$internal
  @override
  ProductMinPrice create() => ProductMinPrice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double?>(value),
    );
  }
}

String _$productMinPriceHash() => r'ed8fa5c40a80758cb4fde36f5957f37d45fa75d3';

abstract class _$ProductMinPrice extends $Notifier<double?> {
  double? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<double?, double?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<double?, double?>,
              double?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(ProductMaxPrice)
final productMaxPriceProvider = ProductMaxPriceProvider._();

final class ProductMaxPriceProvider
    extends $NotifierProvider<ProductMaxPrice, double?> {
  ProductMaxPriceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productMaxPriceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productMaxPriceHash();

  @$internal
  @override
  ProductMaxPrice create() => ProductMaxPrice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double?>(value),
    );
  }
}

String _$productMaxPriceHash() => r'19c908eeb926f54a933af381f50ea192dba4d454';

abstract class _$ProductMaxPrice extends $Notifier<double?> {
  double? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<double?, double?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<double?, double?>,
              double?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Lowest average rating to list; null lists unrated products too.

@ProviderFor(ProductMinRating)
final productMinRatingProvider = ProductMinRatingProvider._();

/// Lowest average rating to list; null lists unrated products too.
final class ProductMinRatingProvider
    extends $NotifierProvider<ProductMinRating, int?> {
  /// Lowest average rating to list; null lists unrated products too.
  ProductMinRatingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productMinRatingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productMinRatingHash();

  @$internal
  @override
  ProductMinRating create() => ProductMinRating();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }
}

String _$productMinRatingHash() => r'05a0405adf8fdefae51fa041c0dd8d15e52d0b3d';

/// Lowest average rating to list; null lists unrated products too.

abstract class _$ProductMinRating extends $Notifier<int?> {
  int? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int?, int?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int?, int?>,
              int?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(ProductPage)
final productPageProvider = ProductPageProvider._();

final class ProductPageProvider extends $NotifierProvider<ProductPage, int> {
  ProductPageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productPageProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productPageHash();

  @$internal
  @override
  ProductPage create() => ProductPage();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$productPageHash() => r'fce3ff540ff500a4c90686a22b21d92a4fc0f5d5';

abstract class _$ProductPage extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(products)
final productsProvider = ProductsProvider._();

final class ProductsProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProductPageModel>,
          ProductPageModel,
          FutureOr<ProductPageModel>
        >
    with $FutureModifier<ProductPageModel>, $FutureProvider<ProductPageModel> {
  ProductsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productsHash();

  @$internal
  @override
  $FutureProviderElement<ProductPageModel> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ProductPageModel> create(Ref ref) {
    return products(ref);
  }
}

String _$productsHash() => r'6e89e6b296a9b00fc99db02b50fb4b6a734805ff';

/// The catalog's opening page as last seen: shown while the new one loads.

@ProviderFor(lastCatalog)
final lastCatalogProvider = LastCatalogProvider._();

/// The catalog's opening page as last seen: shown while the new one loads.

final class LastCatalogProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProductPageModel?>,
          ProductPageModel?,
          FutureOr<ProductPageModel?>
        >
    with
        $FutureModifier<ProductPageModel?>,
        $FutureProvider<ProductPageModel?> {
  /// The catalog's opening page as last seen: shown while the new one loads.
  LastCatalogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lastCatalogProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lastCatalogHash();

  @$internal
  @override
  $FutureProviderElement<ProductPageModel?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ProductPageModel?> create(Ref ref) {
    return lastCatalog(ref);
  }
}

String _$lastCatalogHash() => r'c532b60cc7bf742306b86abf67a7a39252ce261e';

@ProviderFor(productDetail)
final productDetailProvider = ProductDetailFamily._();

final class ProductDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProductModel>,
          ProductModel,
          FutureOr<ProductModel>
        >
    with $FutureModifier<ProductModel>, $FutureProvider<ProductModel> {
  ProductDetailProvider._({
    required ProductDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'productDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productDetailHash();

  @override
  String toString() {
    return r'productDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ProductModel> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ProductModel> create(Ref ref) {
    final argument = this.argument as String;
    return productDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProductDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productDetailHash() => r'b72ef8686a78692f2b4d512c84041dcafd2a299f';

final class ProductDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ProductModel>, String> {
  ProductDetailFamily._()
    : super(
        retry: null,
        name: r'productDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ProductDetailProvider call(String id) =>
      ProductDetailProvider._(argument: id, from: this);

  @override
  String toString() => r'productDetailProvider';
}
