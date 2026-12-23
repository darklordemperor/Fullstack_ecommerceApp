import 'package:ecommerce_frontend/features/cart/domain/entities/buy_again.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/domain/repositories/cart_repository.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/screens/cart_screen.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/checkout_result.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  testWidgets('cart total and checkout count follow checked products only', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [cartRepositoryProvider.overrideWithValue(_CartRepository())],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CartScreen(),
        ),
      ),
    );
    await tester.pumpUntilSettled();

    expect(find.text('Mouse Shop'), findsOneWidget);
    expect(find.text('Checkout (0)'), findsOneWidget);
    expect(find.text('฿0.00'), findsOneWidget);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpUntilSettled();

    expect(find.text('Checkout (1)'), findsOneWidget);
    expect(find.textContaining('450.50'), findsNWidgets(2));
  });
}

class _CartRepository implements CartRepository {
  @override
  Future<BuyAgainResult> buyAgain(String orderId) => throw UnsupportedError('not used');

  @override
  Future<CartModel> get() async {
    return .fromJson({
      'id': 'cart1',
      'items': [
        {
          'product_id': 'p1',
          'seller_id': 's1',
          'seller_name': 'Mouse Shop',
          'name': 'Mouse',
          'price': 450.5,
          'image': '',
          'quantity': 1,
        },
      ],
    });
  }

  @override
  Future<CartModel> add(String productId, int quantity, {String? variantId}) =>
      throw UnimplementedError();

  @override
  Future<CartModel> update(String productId, int quantity, {String? variantId}) =>
      throw UnimplementedError();

  @override
  Future<CartModel> remove(String productId, {String? variantId}) => throw UnimplementedError();

  @override
  Future<CartModel> clear() => throw UnimplementedError();

  @override
  Future<CheckoutResult> checkout(
    List<CartLineSelection> lines,
    String idempotencyKey, {
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
  }) => throw UnimplementedError();

  @override
  Future<CheckoutResult> buyNow(
    String productId,
    int quantity,
    String idempotencyKey, {
    String? variantId,
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
  }) => throw UnimplementedError();

  @override
  Future<void> confirmMockPayment(String reference) => throw UnimplementedError();
}
