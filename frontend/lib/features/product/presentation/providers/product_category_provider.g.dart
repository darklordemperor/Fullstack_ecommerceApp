// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_category_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(productCategoryRepository)
final productCategoryRepositoryProvider = ProductCategoryRepositoryProvider._();

final class ProductCategoryRepositoryProvider
    extends
        $FunctionalProvider<
          ProductCategoryRepository,
          ProductCategoryRepository,
          ProductCategoryRepository
        >
    with $Provider<ProductCategoryRepository> {
  ProductCategoryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productCategoryRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productCategoryRepositoryHash();

  @$internal
  @override
  $ProviderElement<ProductCategoryRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ProductCategoryRepository create(Ref ref) {
    return productCategoryRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProductCategoryRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProductCategoryRepository>(value),
    );
  }
}

String _$productCategoryRepositoryHash() =>
    r'bb1436b9e8c4b60d91fb02c6685d735907c82ec0';

/// The categories as the API lists them. Pulling the catalog to refresh loads
/// them again.

@ProviderFor(loadedCategories)
final loadedCategoriesProvider = LoadedCategoriesProvider._();

/// The categories as the API lists them. Pulling the catalog to refresh loads
/// them again.

final class LoadedCategoriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ProductCategory>>,
          List<ProductCategory>,
          FutureOr<List<ProductCategory>>
        >
    with
        $FutureModifier<List<ProductCategory>>,
        $FutureProvider<List<ProductCategory>> {
  /// The categories as the API lists them. Pulling the catalog to refresh loads
  /// them again.
  LoadedCategoriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'loadedCategoriesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$loadedCategoriesHash();

  @$internal
  @override
  $FutureProviderElement<List<ProductCategory>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProductCategory>> create(Ref ref) {
    return loadedCategories(ref);
  }
}

String _$loadedCategoriesHash() => r'5b0a27b21d76df1252d862b99a8d11ea8fe4bc18';

/// The shop's categories. No page waits for them: the initial ones show until
/// they are loaded, and the last loaded ones when loading fails.

@ProviderFor(productCategories)
final productCategoriesProvider = ProductCategoriesProvider._();

/// The shop's categories. No page waits for them: the initial ones show until
/// they are loaded, and the last loaded ones when loading fails.

final class ProductCategoriesProvider
    extends
        $FunctionalProvider<
          List<ProductCategory>,
          List<ProductCategory>,
          List<ProductCategory>
        >
    with $Provider<List<ProductCategory>> {
  /// The shop's categories. No page waits for them: the initial ones show until
  /// they are loaded, and the last loaded ones when loading fails.
  ProductCategoriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productCategoriesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productCategoriesHash();

  @$internal
  @override
  $ProviderElement<List<ProductCategory>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<ProductCategory> create(Ref ref) {
    return productCategories(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<ProductCategory> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<ProductCategory>>(value),
    );
  }
}

String _$productCategoriesHash() => r'f57a3e87344dc3872693e4813095d8011eb37f47';
