// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'seller_storefront_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(sellerStorefrontRepository)
final sellerStorefrontRepositoryProvider =
    SellerStorefrontRepositoryProvider._();

final class SellerStorefrontRepositoryProvider
    extends
        $FunctionalProvider<
          SellerStorefrontRepository,
          SellerStorefrontRepository,
          SellerStorefrontRepository
        >
    with $Provider<SellerStorefrontRepository> {
  SellerStorefrontRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sellerStorefrontRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sellerStorefrontRepositoryHash();

  @$internal
  @override
  $ProviderElement<SellerStorefrontRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SellerStorefrontRepository create(Ref ref) {
    return sellerStorefrontRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SellerStorefrontRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SellerStorefrontRepository>(value),
    );
  }
}

String _$sellerStorefrontRepositoryHash() =>
    r'a6c0dd3a0eda029bcb5661e69041c5167d33388a';

@ProviderFor(ProductSellerSummary)
final productSellerSummaryProvider = ProductSellerSummaryFamily._();

final class ProductSellerSummaryProvider
    extends $AsyncNotifierProvider<ProductSellerSummary, SellerSummaryData> {
  ProductSellerSummaryProvider._({
    required ProductSellerSummaryFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'productSellerSummaryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productSellerSummaryHash();

  @override
  String toString() {
    return r'productSellerSummaryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ProductSellerSummary create() => ProductSellerSummary();

  @override
  bool operator ==(Object other) {
    return other is ProductSellerSummaryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productSellerSummaryHash() =>
    r'efd3793fdbf23050833bdfd827c63b5e97b426b5';

final class ProductSellerSummaryFamily extends $Family
    with
        $ClassFamilyOverride<
          ProductSellerSummary,
          AsyncValue<SellerSummaryData>,
          SellerSummaryData,
          FutureOr<SellerSummaryData>,
          String
        > {
  ProductSellerSummaryFamily._()
    : super(
        retry: null,
        name: r'productSellerSummaryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ProductSellerSummaryProvider call(String sellerKey) =>
      ProductSellerSummaryProvider._(argument: sellerKey, from: this);

  @override
  String toString() => r'productSellerSummaryProvider';
}

abstract class _$ProductSellerSummary
    extends $AsyncNotifier<SellerSummaryData> {
  late final _$args = ref.$arg as String;
  String get sellerKey => _$args;

  FutureOr<SellerSummaryData> build(String sellerKey);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<SellerSummaryData>, SellerSummaryData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SellerSummaryData>, SellerSummaryData>,
              AsyncValue<SellerSummaryData>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(SellerStorefront)
final sellerStorefrontProvider = SellerStorefrontFamily._();

final class SellerStorefrontProvider
    extends $AsyncNotifierProvider<SellerStorefront, SellerStorefrontData> {
  SellerStorefrontProvider._({
    required SellerStorefrontFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'sellerStorefrontProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$sellerStorefrontHash();

  @override
  String toString() {
    return r'sellerStorefrontProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  SellerStorefront create() => SellerStorefront();

  @override
  bool operator ==(Object other) {
    return other is SellerStorefrontProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$sellerStorefrontHash() => r'7fa56a42e94158475737fae142a83c389e841583';

final class SellerStorefrontFamily extends $Family
    with
        $ClassFamilyOverride<
          SellerStorefront,
          AsyncValue<SellerStorefrontData>,
          SellerStorefrontData,
          FutureOr<SellerStorefrontData>,
          String
        > {
  SellerStorefrontFamily._()
    : super(
        retry: null,
        name: r'sellerStorefrontProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  SellerStorefrontProvider call(String sellerKey) =>
      SellerStorefrontProvider._(argument: sellerKey, from: this);

  @override
  String toString() => r'sellerStorefrontProvider';
}

abstract class _$SellerStorefront extends $AsyncNotifier<SellerStorefrontData> {
  late final _$args = ref.$arg as String;
  String get sellerKey => _$args;

  FutureOr<SellerStorefrontData> build(String sellerKey);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<SellerStorefrontData>, SellerStorefrontData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<SellerStorefrontData>,
                SellerStorefrontData
              >,
              AsyncValue<SellerStorefrontData>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(FollowingSellers)
final followingSellersProvider = FollowingSellersProvider._();

final class FollowingSellersProvider
    extends $AsyncNotifierProvider<FollowingSellers, FollowedSellerPageModel> {
  FollowingSellersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'followingSellersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$followingSellersHash();

  @$internal
  @override
  FollowingSellers create() => FollowingSellers();
}

String _$followingSellersHash() => r'3bb0ed244e8614685d31b3b2b64893a936274fd4';

abstract class _$FollowingSellers
    extends $AsyncNotifier<FollowedSellerPageModel> {
  FutureOr<FollowedSellerPageModel> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<FollowedSellerPageModel>,
              FollowedSellerPageModel
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<FollowedSellerPageModel>,
                FollowedSellerPageModel
              >,
              AsyncValue<FollowedSellerPageModel>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
