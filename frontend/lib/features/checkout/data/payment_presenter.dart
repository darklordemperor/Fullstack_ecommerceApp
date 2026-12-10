import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:material_ui/material_ui.dart';

abstract interface class PaymentPresenter {
  Future<void> present(PaymentSession session);
}

class StripePaymentPresenter implements PaymentPresenter {
  @override
  Future<void> present(PaymentSession session) async {
    if (session.provider != 'stripe') {
      return;
    }
    final publishableKey = session.publishableKey;
    if (publishableKey == null || publishableKey.isEmpty) {
      throw StateError('Stripe publishable key is missing');
    }
    Stripe.publishableKey = publishableKey;
    await Stripe.instance.applySettings();
    await Stripe.instance.initPaymentSheet(
      paymentSheetParameters: SetupPaymentSheetParameters(
        paymentIntentClientSecret: session.clientSecret,
        merchantDisplayName: 'ShopApp',
        style: ThemeMode.system,
      ),
    );
    await Stripe.instance.presentPaymentSheet();
  }
}

/// Whether [error] means the customer closed the payment sheet without
/// paying, which is a choice rather than a failure.
bool isPaymentSheetCancelled(Object error) =>
    error is StripeException && error.error.code == FailureCode.Canceled;
