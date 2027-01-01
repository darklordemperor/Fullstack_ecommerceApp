import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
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
    await _pumpCart(tester, _CartRepository());

    expect(find.text('Mouse Shop'), findsOneWidget);
    expect(find.text('Checkout (0)'), findsOneWidget);
    expect(find.text('฿0.00'), findsOneWidget);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpUntilSettled();

    expect(find.text('Checkout (1)'), findsOneWidget);
    expect(find.textContaining('450.50'), findsNWidgets(2));
  });

  testWidgets('a line is saved for later, and comes back with what is in stock', (tester) async {
    final repository = _CartRepository();
    await _pumpCart(tester, repository);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpUntilSettled();

    await tester.tap(find.byTooltip('Save for later'));
    await tester.pumpUntilSettled();
    expect(find.text('Saved for later (1)'), findsOneWidget);
    expect(find.text('Your cart is empty'), findsOneWidget);
    expect(find.text('Quantity 3'), findsOneWidget);
    expect(find.text('Checkout (0)'), findsOneWidget);

    await tester.tap(find.text('Move to cart'));
    await tester.pumpUntilSettled();
    expect(find.text('Only 2 of 3 added: no more in stock.'), findsOneWidget);
    expect(find.textContaining('Saved for later'), findsNothing);
    expect(find.byKey(AppWidgetKeys.cartLine('p1:')), findsOneWidget);
  });

  testWidgets('a sold-out saved line cannot be moved, only removed', (tester) async {
    final repository = _CartRepository()..savedStock = 0;
    await _pumpCart(tester, repository);
    await tester.tap(find.byTooltip('Save for later'));
    await tester.pumpUntilSettled();

    expect(find.text('Out of stock'), findsOneWidget);
    final move = tester.widget<TextButton>(find.byKey(AppWidgetKeys.moveToCart('p1:')));
    expect(move.onPressed, isNull);

    await tester.tap(find.byTooltip('Remove Mouse from saved items'));
    await tester.pumpUntilSettled();
    expect(repository.removed, 'p1:');
    expect(find.textContaining('Saved for later'), findsNothing);
  });

  testWidgets('a full saved list keeps the line in the cart', (tester) async {
    await _pumpCart(tester, _CartRepository()..listFull = true);
    await tester.tap(find.byTooltip('Save for later'));
    await tester.pumpUntilSettled();
    expect(find.textContaining('up to 50 products'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.cartLine('p1:')), findsOneWidget);
  });
}

Future<void> _pumpCart(WidgetTester tester, CartRepository repository) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [cartRepositoryProvider.overrideWithValue(repository)],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CartScreen(),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

class _CartRepository implements CartRepository {
  int savedStock = 2;
  bool listFull = false;
  String? removed;

  CartModel _cart({int? inCart, int? saved}) {
    Map<String, Object> line(int quantity) => {
      'product_id': 'p1',
      'seller_id': 's1',
      'seller_name': 'Mouse Shop',
      'name': 'Mouse',
      'price_satang': 45050,
      'image': '',
      'quantity': quantity,
    };
    return .fromJson({
      'id': 'cart1',
      'items': [if (inCart != null) line(inCart)],
      'saved_items': [
        if (saved != null) {...line(saved), 'stock': savedStock},
      ],
    });
  }

  @override
  Future<CartModel> saveForLater(CartLineSelection line) async {
    if (listFull) {
      final request = RequestOptions(path: '/cart/save-for-later');
      throw DioException.badResponse(
        statusCode: 409,
        requestOptions: request,
        response: Response<Object?>(
          requestOptions: request,
          statusCode: 409,
          data: {'code': 'saved_items_full'},
        ),
      );
    }
    return _cart(saved: 3);
  }

  @override
  Future<CartModel> moveToCart(CartLineSelection line) async => _cart(inCart: savedStock);

  @override
  Future<CartModel> removeSaved(CartLineSelection line) async {
    removed = line.lineId;
    return _cart();
  }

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
    Map<String, String> notes = const {},
    int points = 0,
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
    String note = '',
    int points = 0,
  }) => throw UnimplementedError();

  @override
  Future<void> confirmMockPayment(String reference) => throw UnimplementedError();
}
