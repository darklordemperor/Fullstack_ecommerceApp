import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/buy_again.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/domain/repositories/cart_repository.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/buy_again_button.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  testWidgets('everything back in the cart opens the cart', (tester) async {
    await _pump(tester, _Cart([_line('Mug', 2, 2)]));
    await tester.tap(find.byKey(AppWidgetKeys.orderBuyAgainButton));
    await tester.pumpUntilSettled();
    expect(find.text('cart page'), findsOneWidget);
  });

  testWidgets('what is missing is listed before the cart opens', (tester) async {
    await _pump(
      tester,
      _Cart([
        _line('Mug', 2, 2),
        _line('Lamp', 3, 1, 'fewer_left'),
        _line('Rug', 1, 0, 'sold_out'),
        _line('Clock', 1, 0, 'unavailable'),
      ]),
    );
    await tester.tap(find.byKey(AppWidgetKeys.orderBuyAgainButton));
    await tester.pumpUntilSettled();
    expect(find.text('Mug'), findsNothing);
    expect(find.text('Only 1 of 3 added: no more in stock.'), findsOneWidget);
    expect(find.text('Sold out.'), findsOneWidget);
    expect(find.text('No longer for sale.'), findsOneWidget);
    await tester.tap(find.text('Open cart'));
    await tester.pumpUntilSettled();
    expect(find.text('cart page'), findsOneWidget);
  });

  testWidgets('nothing left keeps the customer on the order', (tester) async {
    await _pump(tester, _Cart([_line('Rug', 1, 0, 'sold_out')]));
    await tester.tap(find.byKey(AppWidgetKeys.orderBuyAgainButton));
    await tester.pumpUntilSettled();
    expect(find.text('Nothing from this order can be bought now'), findsOneWidget);
    expect(find.text('Open cart'), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.orderBuyAgainButton), findsOneWidget);
  });
}

Map<String, Object?> _line(String name, int requested, int added, [String? reason]) => {
  'name': name,
  'requested': requested,
  'added': added,
  'reason': reason,
};

Future<void> _pump(WidgetTester tester, _Cart cart) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: BuyAgainButton(orderId: 'o1')),
      ),
      GoRoute(
        path: '/cart',
        builder: (_, _) => const Scaffold(body: Text('cart page')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [cartRepositoryProvider.overrideWithValue(cart)],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

class _Cart extends Fake implements CartRepository {
  @override
  Future<CartModel> saveForLater(CartLineSelection line) => throw UnsupportedError('not used');

  @override
  Future<CartModel> moveToCart(CartLineSelection line) => throw UnsupportedError('not used');

  @override
  Future<CartModel> removeSaved(CartLineSelection line) => throw UnsupportedError('not used');

  _Cart(this.lines);

  final List<Map<String, Object?>> lines;

  @override
  Future<CartModel> get() async => const CartModel(id: 'c1', items: []);

  @override
  Future<BuyAgainResult> buyAgain(String orderId) async => .fromJson({
    'cart': {'id': 'c1', 'items': <Object?>[]},
    'added': lines.fold(0, (sum, line) => sum + (line['added']! as int)),
    'lines': lines,
  });
}
