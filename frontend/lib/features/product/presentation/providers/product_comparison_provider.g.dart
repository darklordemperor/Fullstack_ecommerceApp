// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_comparison_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The products chosen for comparing, by id, oldest first. They stay on the
/// device, only while the app runs, and are forgotten at sign-out.

@ProviderFor(ProductComparison)
final productComparisonProvider = ProductComparisonProvider._();

/// The products chosen for comparing, by id, oldest first. They stay on the
/// device, only while the app runs, and are forgotten at sign-out.
final class ProductComparisonProvider
    extends $NotifierProvider<ProductComparison, List<String>> {
  /// The products chosen for comparing, by id, oldest first. They stay on the
  /// device, only while the app runs, and are forgotten at sign-out.
  ProductComparisonProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productComparisonProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productComparisonHash();

  @$internal
  @override
  ProductComparison create() => ProductComparison();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$productComparisonHash() => r'33a43ea03622af0164de27e4243681d9213cd144';

/// The products chosen for comparing, by id, oldest first. They stay on the
/// device, only while the app runs, and are forgotten at sign-out.

abstract class _$ProductComparison extends $Notifier<List<String>> {
  List<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<String>, List<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<String>, List<String>>,
              List<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
