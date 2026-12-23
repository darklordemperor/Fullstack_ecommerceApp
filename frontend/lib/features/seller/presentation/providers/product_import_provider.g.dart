// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_import_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(productImportRepository)
final productImportRepositoryProvider = ProductImportRepositoryProvider._();

final class ProductImportRepositoryProvider
    extends
        $FunctionalProvider<
          ProductImportRepository,
          ProductImportRepository,
          ProductImportRepository
        >
    with $Provider<ProductImportRepository> {
  ProductImportRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productImportRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productImportRepositoryHash();

  @$internal
  @override
  $ProviderElement<ProductImportRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ProductImportRepository create(Ref ref) {
    return productImportRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProductImportRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProductImportRepository>(value),
    );
  }
}

String _$productImportRepositoryHash() =>
    r'0ab9290f5193ccd7c3a1745239b61f0acb006f2c';

/// The file being added: nothing yet, what the check found, or what was
/// added. Loading and errors are those of the last step.

@ProviderFor(ProductImport)
final productImportProvider = ProductImportProvider._();

/// The file being added: nothing yet, what the check found, or what was
/// added. Loading and errors are those of the last step.
final class ProductImportProvider
    extends $AsyncNotifierProvider<ProductImport, ProductImportResult?> {
  /// The file being added: nothing yet, what the check found, or what was
  /// added. Loading and errors are those of the last step.
  ProductImportProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productImportProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productImportHash();

  @$internal
  @override
  ProductImport create() => ProductImport();
}

String _$productImportHash() => r'b87972d19cdeb349e7f586764e5084e95fc97924';

/// The file being added: nothing yet, what the check found, or what was
/// added. Loading and errors are those of the last step.

abstract class _$ProductImport extends $AsyncNotifier<ProductImportResult?> {
  FutureOr<ProductImportResult?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<ProductImportResult?>, ProductImportResult?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<ProductImportResult?>,
                ProductImportResult?
              >,
              AsyncValue<ProductImportResult?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
