import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/checkout_result.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'checkout_flow_provider.g.dart';

class CheckoutFlowState {
  const CheckoutFlowState({
    this.isSubmitting = false,
    this.successSerial = 0,
    this.errorSerial = 0,
    this.error,
    this.checkoutId,
    this.orderIds = const [],
  });

  final bool isSubmitting;
  final int successSerial;
  final int errorSerial;
  final Object? error;
  final String? checkoutId;
  final List<String> orderIds;

  CheckoutFlowState copyWith({
    bool? isSubmitting,
    int? successSerial,
    int? errorSerial,
    Object? error,
    bool clearError = false,
    String? checkoutId,
    List<String>? orderIds,
    bool clearCompletion = false,
  }) {
    return CheckoutFlowState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      successSerial: successSerial ?? this.successSerial,
      errorSerial: errorSerial ?? this.errorSerial,
      error: clearError ? null : error ?? this.error,
      checkoutId: clearCompletion ? null : checkoutId ?? this.checkoutId,
      orderIds: clearCompletion ? const [] : orderIds ?? this.orderIds,
    );
  }
}

@Riverpod(keepAlive: true)
class CheckoutFlow extends _$CheckoutFlow {
  @override
  CheckoutFlowState build() {
    ref.watch(sessionEpochProvider);
    return const CheckoutFlowState();
  }

  Future<void> checkout(
    List<CartLineSelection> lines, {
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
    Map<String, String> notes = const {},
    int points = 0,
  }) async {
    if (state.isSubmitting) return;
    state = state.copyWith(isSubmitting: true, clearError: true, clearCompletion: true);
    try {
      final result = await ref
          .read(cartProvider.notifier)
          .checkout(
            lines,
            couponCode: couponCode,
            sellerCouponCode: sellerCouponCode,
            platformCouponCode: platformCouponCode,
            addressId: addressId,
            notes: notes,
            points: points,
          );
      if (result == null) {
        if (!ref.mounted) return;
        state = state.copyWith(isSubmitting: false);
        return;
      }
      if (!ref.mounted) return;
      state = state.copyWith(
        isSubmitting: false,
        successSerial: state.successSerial + 1,
        checkoutId: result.checkoutId,
        orderIds: result.orderIds,
      );
    } catch (error) {
      final failedCheckout = error is CheckoutAttemptException ? error.result : null;
      if (!ref.mounted) return;
      state = state.copyWith(
        isSubmitting: false,
        error: error is CheckoutAttemptException ? error.cause : error,
        errorSerial: state.errorSerial + 1,
        checkoutId: failedCheckout?.checkoutId,
        orderIds: failedCheckout?.orderIds,
      );
    }
  }

  Future<void> buyNow(
    String productId,
    int quantity, {
    String? variantId,
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
    String note = '',
    int points = 0,
  }) async {
    if (state.isSubmitting) return;
    state = state.copyWith(isSubmitting: true, clearError: true, clearCompletion: true);
    try {
      final result = await ref
          .read(cartProvider.notifier)
          .buyNow(
            productId,
            quantity,
            variantId: variantId,
            couponCode: couponCode,
            sellerCouponCode: sellerCouponCode,
            platformCouponCode: platformCouponCode,
            addressId: addressId,
            note: note,
            points: points,
          );
      if (result == null) {
        if (!ref.mounted) return;
        state = state.copyWith(isSubmitting: false);
        return;
      }
      if (!ref.mounted) return;
      state = state.copyWith(
        isSubmitting: false,
        successSerial: state.successSerial + 1,
        checkoutId: result.checkoutId,
        orderIds: result.orderIds,
      );
    } catch (error) {
      final failedCheckout = error is CheckoutAttemptException ? error.result : null;
      if (!ref.mounted) return;
      state = state.copyWith(
        isSubmitting: false,
        error: error is CheckoutAttemptException ? error.cause : error,
        errorSerial: state.errorSerial + 1,
        checkoutId: failedCheckout?.checkoutId,
        orderIds: failedCheckout?.orderIds,
      );
    }
  }
}
