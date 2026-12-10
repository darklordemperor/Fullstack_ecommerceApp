// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'checkout_flow_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(CheckoutFlow)
final checkoutFlowProvider = CheckoutFlowProvider._();

final class CheckoutFlowProvider
    extends $NotifierProvider<CheckoutFlow, CheckoutFlowState> {
  CheckoutFlowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'checkoutFlowProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$checkoutFlowHash();

  @$internal
  @override
  CheckoutFlow create() => CheckoutFlow();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CheckoutFlowState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CheckoutFlowState>(value),
    );
  }
}

String _$checkoutFlowHash() => r'53ce3417a5aa25e2a0de50b570a39d6a113237ff';

abstract class _$CheckoutFlow extends $Notifier<CheckoutFlowState> {
  CheckoutFlowState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CheckoutFlowState, CheckoutFlowState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CheckoutFlowState, CheckoutFlowState>,
              CheckoutFlowState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
