// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'seller_product_mutation_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(SellerProductMutation)
final sellerProductMutationProvider = SellerProductMutationProvider._();

final class SellerProductMutationProvider
    extends
        $NotifierProvider<SellerProductMutation, SellerProductMutationState> {
  SellerProductMutationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sellerProductMutationProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sellerProductMutationHash();

  @$internal
  @override
  SellerProductMutation create() => SellerProductMutation();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SellerProductMutationState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SellerProductMutationState>(value),
    );
  }
}

String _$sellerProductMutationHash() =>
    r'36d9355e58c84ff099d86f70c76dce5c91541f0f';

abstract class _$SellerProductMutation
    extends $Notifier<SellerProductMutationState> {
  SellerProductMutationState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<SellerProductMutationState, SellerProductMutationState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                SellerProductMutationState,
                SellerProductMutationState
              >,
              SellerProductMutationState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
