import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce_frontend/features/address/presentation/widgets/checkout_address_section.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/checkout_result.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/order_note.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/shipping_quote.dart';
import 'package:ecommerce_frontend/features/checkout/domain/repositories/shipping_repository.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/shipping_quote_provider.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/points/domain/entities/points_models.dart';
import 'package:ecommerce_frontend/features/points/presentation/providers/points_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/providers/voucher_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/scroll_helpers.dart';
import 'helpers/settle.dart';
import 'helpers/voucher_fakes.dart';

void main() {
  test('shipping quote keys round-trip the selected lines', () {
    const lines = <ShippingQuoteLine>[
      (productId: 'p1', variantId: '', quantity: 2),
      (productId: 'p2', variantId: 'red', quantity: 1),
    ];
    final key = shippingQuoteKey(lines);
    expect(shippingQuoteLines(key), lines);
    expect(shippingQuoteLines(''), isEmpty);
  });

  test('shop rates and order shipping parse from the API', () {
    final profile = SellerProfileModel.fromJson({
      'shipping_fee_satang': 4000,
      'free_shipping_min_satang': 50000,
    });
    expect(profile.shippingFeeSatang, 4000);
    expect(profile.freeShippingMinSatang, 50000);
    const draft = SellerProfileDraft(
      description: '',
      logoUrl: '',
      bannerUrl: '',
      location: '',
      shippingPolicy: '',
      returnPolicy: '',
      shippingFeeSatang: 4000,
      freeShippingMinSatang: 50000,
    );
    expect(draft.toJson()['shipping_fee_satang'], 4000);
    expect(draft.toJson()['free_shipping_min_satang'], 50000);
    final order = OrderModel.fromJson({
      'id': 'o1',
      'status': 'paid',
      'payment_status': 'paid',
      'total_satang': 34000,
      'shipping_cost_satang': 4000,
      'items': <Object>[],
    });
    expect(order.shippingCostSatang, 4000);
  });

  testWidgets('checkout adds each shop\'s quoted shipping to the total', (tester) async {
    final shipping = _ShippingRepositoryFake(4000);
    await _pumpCheckout(tester, shipping);

    // The delivery row names the fee and the days, not "Free".
    final delivery = find.ancestor(
      of: find.text('Standard Delivery'),
      matching: find.byType(ListTile),
    );
    await revealInList(tester, delivery);
    expect(find.descendant(of: delivery, matching: find.textContaining('40.00')), findsOneWidget);
    expect(find.text('Arrives Jan 5'), findsOneWidget);

    final row = find.byKey(AppWidgetKeys.checkoutShippingRow);
    await revealInList(tester, row);
    expect(find.descendant(of: row, matching: find.textContaining('40.00')), findsOneWidget);
    expect(shipping.requests.single.single.quantity, 1);
    // The cart stub holds one item at 999,999.99 baht.
    expect(find.textContaining('1,000,039.99'), findsWidgets);
  });

  testWidgets('the order goes to the chosen address after its card scrolls away', (tester) async {
    // A short phone at 200% text: placing the order scrolls the "Deliver to"
    // card out of the lazy list, which unbuilds it.
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cart = _RecordingCart();
    await _pumpCheckout(tester, _ShippingRepositoryFake(4000), textScale: 2, cart: cart);

    final card = find.byKey(AppWidgetKeys.checkoutAddressCard);
    await revealInList(tester, find.descendant(of: card, matching: find.text('Change')));
    await tester.tap(find.descendant(of: card, matching: find.text('Change')));
    await tester.pumpUntilSettled();
    final legacy = find.byKey(AppWidgetKeys.checkoutAddressOption('addr-legacy'));
    await tester.scrollUntilVisible(
      legacy,
      100,
      scrollable: find.descendant(
        of: find.byType(CheckoutAddressSheet),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpUntilSettled();
    await tester.tap(legacy);
    await tester.pumpUntilSettled();

    // Scroll on toward the order summary until the list really drops the
    // card: kept in the cache area it is only offstage, and still watching.
    final builtCard = find.byKey(AppWidgetKeys.checkoutAddressCard, skipOffstage: false);
    for (int drag = 0; drag < 40 && builtCard.evaluate().isNotEmpty; drag++) {
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -300));
      await tester.pumpUntilSettled();
    }
    expect(builtCard, findsNothing, reason: 'the card must be unbuilt for this check to matter');
    // What matters is the id checkout sends, not only the remembered choice:
    // the book behind it was auto-disposed with the card too.
    final placeOrder = find.byKey(AppWidgetKeys.checkoutPlaceOrderButton);
    await revealInList(tester, placeOrder);
    await tester.tap(placeOrder);
    await tester.pumpUntilSettled();
    expect(cart.addressIds, ['addr-legacy']);
  });

  testWidgets('points are only spent when the customer says so', (tester) async {
    final cart = _RecordingCart();
    await _pumpCheckout(tester, _ShippingRepositoryFake(0), cart: cart, points: 1000000);
    final placeOrder = find.byKey(AppWidgetKeys.checkoutPlaceOrderButton);
    await tester.tap(placeOrder);
    await tester.pumpUntilSettled();
    final tile = find.byKey(AppWidgetKeys.checkoutPoints);
    await revealInList(tester, tile);
    await tester.tap(tile);
    await tester.pumpUntilSettled();
    await tester.tap(placeOrder);
    await tester.pumpUntilSettled();
    // Half of the products, in whole baht.
    final items = cart.state.requireValue.total;
    expect(cart.points, [0, items ~/ 2]);
    expect(find.byKey(AppWidgetKeys.checkoutPointsRow, skipOffstage: false), findsOneWidget);
  });

  testWidgets('a note to the shop goes with the order, also after its field scrolls away', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cart = _RecordingCart();
    await _pumpCheckout(tester, _ShippingRepositoryFake(0), textScale: 2, cart: cart);
    final sellerId = cart.state.requireValue.items.single.sellerId;
    final field = find.byKey(AppWidgetKeys.checkoutNote(sellerId));
    await revealInList(tester, field);
    await tester.enterText(field, ' Leave it at the front desk ');
    await tester.pumpUntilSettled();

    final placeOrder = find.byKey(AppWidgetKeys.checkoutPlaceOrderButton);
    await revealInList(tester, placeOrder);
    await tester.tap(placeOrder);
    await tester.pumpUntilSettled();
    expect(cart.notes, [
      {sellerId: 'Leave it at the front desk'},
    ]);
  });

  test('notes are sent only for the shops of the checkout', () {
    expect(
      OrderNote.forSellers({'b': 'two', 'a': ' one ', 'c': 'three', 'd': ' '}, ['b', 'a', 'd']),
      {'a': 'one', 'b': 'two'},
    );
    final order = OrderModel.fromJson({
      'id': 'o1',
      'customer_note': 'Ring twice',
      'items': <Object>[],
    });
    expect(order.customerNote, 'Ring twice');
  });

  testWidgets('buying now during a flash sale adds up the sale price', (tester) async {
    final product = ProductModel.fromJson({
      'id': 'p1',
      'name': 'Lamp',
      'price_satang': 10000,
      'stock': 5,
      'flash_sale': {
        'id': 'sale',
        'discount_percent': 20,
        'sale_price_satang': 8000,
        'ends_at': '2999-01-01T00:00:00Z',
      },
    });
    await _pumpCheckout(tester, _ShippingRepositoryFake(4000), buyNow: product);

    await revealInList(tester, find.byKey(AppWidgetKeys.checkoutShippingRow));
    expect(find.textContaining('200.00'), findsWidgets);
    expect(find.textContaining('240.00'), findsNothing);
  });

  testWidgets('a shop on holiday blocks the order and says when it is back', (tester) async {
    await _pumpCheckout(tester, _ShippingRepositoryFake(0, holidayUntil: '2999-01-05'));

    expect(
      find.text('Shop is on holiday and takes orders again on January 5, 2999.'),
      findsOneWidget,
    );
    final placeOrder = find.byKey(AppWidgetKeys.checkoutPlaceOrderButton);
    expect(tester.widget<ButtonStyleButton>(placeOrder).onPressed, isNull);
  });

  testWidgets('checkout shows free shipping when no shop charges', (tester) async {
    await _pumpCheckout(tester, _ShippingRepositoryFake(0));

    final row = find.byKey(AppWidgetKeys.checkoutShippingRow);
    await revealInList(tester, row);
    expect(find.descendant(of: row, matching: find.text('Free')), findsOneWidget);
  });
}

Future<void> _pumpCheckout(
  WidgetTester tester,
  ShippingRepository shipping, {
  double textScale = 1,
  Cart? cart,
  ProductModel? buyNow,
  int points = 0,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(SignedInAuthStub.new),
        appSettingsProvider.overrideWith(() => SettingsStub('en')),
        cartProvider.overrideWith(() => cart ?? CartStub()),
        addressRepositoryProvider.overrideWithValue(AddressRepositoryStub()),
        shippingRepositoryProvider.overrideWithValue(shipping),
        voucherRepositoryProvider.overrideWithValue(FakeVoucherRepository()),
        pointsWalletProvider.overrideWith((ref) async => PointsWallet(balance: points)),
        if (buyNow != null) productDetailProvider(buyNow.id).overrideWith((ref) async => buyNow),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
        home: CheckoutScreen(productId: buyNow?.id, quantity: buyNow == null ? null : 2),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

/// Records the address each checkout is placed with.
class _RecordingCart extends CartStub {
  final addressIds = <String?>[];
  final notes = <Map<String, String>>[];
  final points = <int>[];

  @override
  Future<CheckoutResult?> checkout(
    List<CartLineSelection> lines, {
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
    Map<String, String> notes = const {},
    int points = 0,
  }) async {
    addressIds.add(addressId);
    this.notes.add(notes);
    this.points.add(points);
    return null;
  }
}

class _ShippingRepositoryFake implements ShippingRepository {
  _ShippingRepositoryFake(this.shippingSatang, {this.holidayUntil});

  final String? holidayUntil;

  final int shippingSatang;
  final requests = <List<ShippingQuoteLine>>[];

  @override
  Future<ShippingQuote> quote(List<ShippingQuoteLine> lines) async {
    requests.add(lines);
    return ShippingQuote(
      sellers: [
        SellerShippingQuote(
          sellerId: 'seller-1',
          sellerName: 'Shop',
          subtotalSatang: 99999999,
          shippingSatang: shippingSatang,
          freeShippingMinSatang: 0,
          holidayUntil: holidayUntil,
          deliveryWindow: .new(from: DateTime(2027, 1, 5), until: DateTime(2027, 1, 5)),
        ),
      ],
      shippingSatang: shippingSatang,
    );
  }
}
