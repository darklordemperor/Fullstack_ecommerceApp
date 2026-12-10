// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(cartRepository)
final cartRepositoryProvider = CartRepositoryProvider._();

final class CartRepositoryProvider
    extends $FunctionalProvider<CartRepository, CartRepository, CartRepository>
    with $Provider<CartRepository> {
  CartRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cartRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cartRepositoryHash();

  @$internal
  @override
  $ProviderElement<CartRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CartRepository create(Ref ref) {
    return cartRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CartRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CartRepository>(value),
    );
  }
}

String _$cartRepositoryHash() => r'cf9b1b7d5b847927a74b29e49b680c2484b790d8';

@ProviderFor(paymentPresenter)
final paymentPresenterProvider = PaymentPresenterProvider._();

final class PaymentPresenterProvider
    extends
        $FunctionalProvider<
          PaymentPresenter,
          PaymentPresenter,
          PaymentPresenter
        >
    with $Provider<PaymentPresenter> {
  PaymentPresenterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'paymentPresenterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$paymentPresenterHash();

  @$internal
  @override
  $ProviderElement<PaymentPresenter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PaymentPresenter create(Ref ref) {
    return paymentPresenter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PaymentPresenter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PaymentPresenter>(value),
    );
  }
}

String _$paymentPresenterHash() => r'a8c644485664bbc182c217b79c6169942b948f42';

/// Owns all cart mutations so widgets never talk to the repository directly.
///
/// Quantity changes and removals are applied optimistically: the local state
/// updates immediately, then is replaced by the server's authoritative cart.
/// On failure the previous state is restored and the error is rethrown so the
/// caller can surface it.

@ProviderFor(Cart)
final cartProvider = CartProvider._();

/// Owns all cart mutations so widgets never talk to the repository directly.
///
/// Quantity changes and removals are applied optimistically: the local state
/// updates immediately, then is replaced by the server's authoritative cart.
/// On failure the previous state is restored and the error is rethrown so the
/// caller can surface it.
final class CartProvider extends $AsyncNotifierProvider<Cart, CartModel> {
  /// Owns all cart mutations so widgets never talk to the repository directly.
  ///
  /// Quantity changes and removals are applied optimistically: the local state
  /// updates immediately, then is replaced by the server's authoritative cart.
  /// On failure the previous state is restored and the error is rethrown so the
  /// caller can surface it.
  CartProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cartProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cartHash();

  @$internal
  @override
  Cart create() => Cart();
}

String _$cartHash() => r'8a6360621be1a448a96707b3e78553cd856b54b8';

/// Owns all cart mutations so widgets never talk to the repository directly.
///
/// Quantity changes and removals are applied optimistically: the local state
/// updates immediately, then is replaced by the server's authoritative cart.
/// On failure the previous state is restored and the error is rethrown so the
/// caller can surface it.

abstract class _$Cart extends $AsyncNotifier<CartModel> {
  FutureOr<CartModel> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<CartModel>, CartModel>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<CartModel>, CartModel>,
              AsyncValue<CartModel>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
