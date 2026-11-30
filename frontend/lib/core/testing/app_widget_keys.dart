import 'package:flutter/foundation.dart';

/// Stable widget selectors shared by integration tests and production widgets.
abstract final class AppWidgetKeys {
  static const loginEmailField = ValueKey<String>('login-email-field');
  static const loginPasswordField = ValueKey<String>('login-password-field');
  static const loginSubmitButton = ValueKey<String>('login-submit-button');
  static const homeScreen = ValueKey<String>('home-screen');
  static const homeProfileButton = ValueKey<String>('home-profile-button');
  static const homeCartButton = ValueKey<String>('home-cart-button');
  static const profileLogoutButton = ValueKey<String>('profile-logout-button');
  static const productAddToCartButton = ValueKey<String>('product-add-to-cart-button');
  static const cartCheckoutButton = ValueKey<String>('cart-checkout-button');
  static const checkoutPlaceOrderButton = ValueKey<String>('checkout-place-order-button');

  static ValueKey<String> productCard(String productId) =>
      ValueKey<String>('product-card-$productId');

  static ValueKey<String> cartLineCheckbox(String lineId) =>
      ValueKey<String>('cart-line-checkbox-$lineId');

  static ValueKey<String> orderLine(String orderId, int index) =>
      ValueKey<String>('order-line-$orderId:$index');
}
