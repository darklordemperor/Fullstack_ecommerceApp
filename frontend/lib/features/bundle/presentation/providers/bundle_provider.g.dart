// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bundle_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(bundleRepository)
final bundleRepositoryProvider = BundleRepositoryProvider._();

final class BundleRepositoryProvider
    extends
        $FunctionalProvider<
          BundleRepository,
          BundleRepository,
          BundleRepository
        >
    with $Provider<BundleRepository> {
  BundleRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bundleRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bundleRepositoryHash();

  @$internal
  @override
  $ProviderElement<BundleRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BundleRepository create(Ref ref) {
    return bundleRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BundleRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BundleRepository>(value),
    );
  }
}

String _$bundleRepositoryHash() => r'b6d5aa93f4f845c36af32f2940f11b8f170dcf9b';

/// The bundles with a product that can be bought now.

@ProviderFor(productBundles)
final productBundlesProvider = ProductBundlesFamily._();

/// The bundles with a product that can be bought now.

final class ProductBundlesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<BundleOfferModel>>,
          List<BundleOfferModel>,
          FutureOr<List<BundleOfferModel>>
        >
    with
        $FutureModifier<List<BundleOfferModel>>,
        $FutureProvider<List<BundleOfferModel>> {
  /// The bundles with a product that can be bought now.
  ProductBundlesProvider._({
    required ProductBundlesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'productBundlesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productBundlesHash();

  @override
  String toString() {
    return r'productBundlesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<BundleOfferModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<BundleOfferModel>> create(Ref ref) {
    final argument = this.argument as String;
    return productBundles(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProductBundlesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productBundlesHash() => r'ca4136eb53582aae3ad6e504ed32e33550afa9c1';

/// The bundles with a product that can be bought now.

final class ProductBundlesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<BundleOfferModel>>, String> {
  ProductBundlesFamily._()
    : super(
        retry: null,
        name: r'productBundlesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The bundles with a product that can be bought now.

  ProductBundlesProvider call(String productId) =>
      ProductBundlesProvider._(argument: productId, from: this);

  @override
  String toString() => r'productBundlesProvider';
}

/// What the signed-in seller sells together.

@ProviderFor(MyBundles)
final myBundlesProvider = MyBundlesProvider._();

/// What the signed-in seller sells together.
final class MyBundlesProvider
    extends $AsyncNotifierProvider<MyBundles, List<SellerBundleModel>> {
  /// What the signed-in seller sells together.
  MyBundlesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myBundlesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myBundlesHash();

  @$internal
  @override
  MyBundles create() => MyBundles();
}

String _$myBundlesHash() => r'0fb09dcaa692dd39fb7db06b74c386a92f2fa052';

/// What the signed-in seller sells together.

abstract class _$MyBundles extends $AsyncNotifier<List<SellerBundleModel>> {
  FutureOr<List<SellerBundleModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<List<SellerBundleModel>>,
              List<SellerBundleModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<SellerBundleModel>>,
                List<SellerBundleModel>
              >,
              AsyncValue<List<SellerBundleModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
