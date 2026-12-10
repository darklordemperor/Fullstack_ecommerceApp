// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'flash_sale_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(flashSaleRepository)
final flashSaleRepositoryProvider = FlashSaleRepositoryProvider._();

final class FlashSaleRepositoryProvider
    extends
        $FunctionalProvider<
          FlashSaleRepository,
          FlashSaleRepository,
          FlashSaleRepository
        >
    with $Provider<FlashSaleRepository> {
  FlashSaleRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'flashSaleRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$flashSaleRepositoryHash();

  @$internal
  @override
  $ProviderElement<FlashSaleRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FlashSaleRepository create(Ref ref) {
    return flashSaleRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FlashSaleRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FlashSaleRepository>(value),
    );
  }
}

String _$flashSaleRepositoryHash() =>
    r'5d1e8ba6cf430b17ce64094854edbb3234c82699';

/// Products on flash sale now, the sale ending soonest first.

@ProviderFor(activeFlashSales)
final activeFlashSalesProvider = ActiveFlashSalesProvider._();

/// Products on flash sale now, the sale ending soonest first.

final class ActiveFlashSalesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ProductModel>>,
          List<ProductModel>,
          FutureOr<List<ProductModel>>
        >
    with
        $FutureModifier<List<ProductModel>>,
        $FutureProvider<List<ProductModel>> {
  /// Products on flash sale now, the sale ending soonest first.
  ActiveFlashSalesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeFlashSalesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeFlashSalesHash();

  @$internal
  @override
  $FutureProviderElement<List<ProductModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProductModel>> create(Ref ref) {
    return activeFlashSales(ref);
  }
}

String _$activeFlashSalesHash() => r'fd6ba0eb6a8987b2673e6363fb09b1274807489c';

/// The seller's sales, a page at a time, newest start first.

@ProviderFor(SellerFlashSales)
final sellerFlashSalesProvider = SellerFlashSalesProvider._();

/// The seller's sales, a page at a time, newest start first.
final class SellerFlashSalesProvider
    extends
        $AsyncNotifierProvider<SellerFlashSales, PagedList<FlashSaleModel>> {
  /// The seller's sales, a page at a time, newest start first.
  SellerFlashSalesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sellerFlashSalesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sellerFlashSalesHash();

  @$internal
  @override
  SellerFlashSales create() => SellerFlashSales();
}

String _$sellerFlashSalesHash() => r'3c9182ebc430742c990eb1bbee1b2be2f6af7d36';

/// The seller's sales, a page at a time, newest start first.

abstract class _$SellerFlashSales
    extends $AsyncNotifier<PagedList<FlashSaleModel>> {
  FutureOr<PagedList<FlashSaleModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<FlashSaleModel>>,
              PagedList<FlashSaleModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<FlashSaleModel>>,
                PagedList<FlashSaleModel>
              >,
              AsyncValue<PagedList<FlashSaleModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(FlashSaleEditor)
final flashSaleEditorProvider = FlashSaleEditorProvider._();

final class FlashSaleEditorProvider
    extends $NotifierProvider<FlashSaleEditor, FlashSaleEditorState> {
  FlashSaleEditorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'flashSaleEditorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$flashSaleEditorHash();

  @$internal
  @override
  FlashSaleEditor create() => FlashSaleEditor();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FlashSaleEditorState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FlashSaleEditorState>(value),
    );
  }
}

String _$flashSaleEditorHash() => r'81506859dd12daaa56ecb99d96a8cc063e6eb08c';

abstract class _$FlashSaleEditor extends $Notifier<FlashSaleEditorState> {
  FlashSaleEditorState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FlashSaleEditorState, FlashSaleEditorState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FlashSaleEditorState, FlashSaleEditorState>,
              FlashSaleEditorState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
