// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'opened_product_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The product card tapped last: its page opens with this while it loads.

@ProviderFor(OpenedProduct)
final openedProductProvider = OpenedProductProvider._();

/// The product card tapped last: its page opens with this while it loads.
final class OpenedProductProvider
    extends $NotifierProvider<OpenedProduct, ProductPreview?> {
  /// The product card tapped last: its page opens with this while it loads.
  OpenedProductProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'openedProductProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$openedProductHash();

  @$internal
  @override
  OpenedProduct create() => OpenedProduct();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProductPreview? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProductPreview?>(value),
    );
  }
}

String _$openedProductHash() => r'f091c10340d01ea13730b287e369131a4dd7ac00';

/// The product card tapped last: its page opens with this while it loads.

abstract class _$OpenedProduct extends $Notifier<ProductPreview?> {
  ProductPreview? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ProductPreview?, ProductPreview?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ProductPreview?, ProductPreview?>,
              ProductPreview?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
