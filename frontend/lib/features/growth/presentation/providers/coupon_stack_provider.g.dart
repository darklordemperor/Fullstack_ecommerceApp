// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'coupon_stack_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(CouponStack)
final couponStackProvider = CouponStackProvider._();

final class CouponStackProvider
    extends $NotifierProvider<CouponStack, AsyncValue<CouponStackQuoteModel?>> {
  CouponStackProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'couponStackProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$couponStackHash();

  @$internal
  @override
  CouponStack create() => CouponStack();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<CouponStackQuoteModel?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<CouponStackQuoteModel?>>(
        value,
      ),
    );
  }
}

String _$couponStackHash() => r'08a3037166704d04359df46cc8f9b26fcfec828f';

abstract class _$CouponStack
    extends $Notifier<AsyncValue<CouponStackQuoteModel?>> {
  AsyncValue<CouponStackQuoteModel?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<CouponStackQuoteModel?>,
              AsyncValue<CouponStackQuoteModel?>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<CouponStackQuoteModel?>,
                AsyncValue<CouponStackQuoteModel?>
              >,
              AsyncValue<CouponStackQuoteModel?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
