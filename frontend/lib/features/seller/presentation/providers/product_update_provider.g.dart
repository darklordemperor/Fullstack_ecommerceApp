// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_update_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(productUpdateRepository)
final productUpdateRepositoryProvider = ProductUpdateRepositoryProvider._();

final class ProductUpdateRepositoryProvider
    extends
        $FunctionalProvider<
          ProductUpdateRepository,
          ProductUpdateRepository,
          ProductUpdateRepository
        >
    with $Provider<ProductUpdateRepository> {
  ProductUpdateRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productUpdateRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productUpdateRepositoryHash();

  @$internal
  @override
  $ProviderElement<ProductUpdateRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ProductUpdateRepository create(Ref ref) {
    return productUpdateRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProductUpdateRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProductUpdateRepository>(value),
    );
  }
}

String _$productUpdateRepositoryHash() =>
    r'4077c2a34e638f9a59b775d429af22ad02a77b3d';

/// The edited file: nothing yet, what the check found, or what was saved.
/// Loading and errors are those of the last step.

@ProviderFor(ProductUpdate)
final productUpdateProvider = ProductUpdateProvider._();

/// The edited file: nothing yet, what the check found, or what was saved.
/// Loading and errors are those of the last step.
final class ProductUpdateProvider
    extends $AsyncNotifierProvider<ProductUpdate, ProductUpdateResult?> {
  /// The edited file: nothing yet, what the check found, or what was saved.
  /// Loading and errors are those of the last step.
  ProductUpdateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productUpdateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productUpdateHash();

  @$internal
  @override
  ProductUpdate create() => ProductUpdate();
}

String _$productUpdateHash() => r'8c9f53a593cffbde42c15a5090a026f48b7f35f2';

/// The edited file: nothing yet, what the check found, or what was saved.
/// Loading and errors are those of the last step.

abstract class _$ProductUpdate extends $AsyncNotifier<ProductUpdateResult?> {
  FutureOr<ProductUpdateResult?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<ProductUpdateResult?>, ProductUpdateResult?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<ProductUpdateResult?>,
                ProductUpdateResult?
              >,
              AsyncValue<ProductUpdateResult?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
