import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/shipping_quote.dart';
import 'package:ecommerce_frontend/features/checkout/domain/repositories/shipping_repository.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/shipping_quote_provider.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/scroll_helpers.dart';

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

    final row = find.byKey(AppWidgetKeys.checkoutShippingRow);
    await revealInList(tester, row);
    expect(find.descendant(of: row, matching: find.textContaining('40.00')), findsOneWidget);
    expect(shipping.requests.single.single.quantity, 1);
    // The cart stub holds one item at 999,999.99 baht.
    expect(find.textContaining('1,000,039.99'), findsWidgets);
  });

  testWidgets('checkout shows free shipping when no shop charges', (tester) async {
    await _pumpCheckout(tester, _ShippingRepositoryFake(0));

    final row = find.byKey(AppWidgetKeys.checkoutShippingRow);
    await revealInList(tester, row);
    expect(find.descendant(of: row, matching: find.text('Free')), findsOneWidget);
  });
}

Future<void> _pumpCheckout(WidgetTester tester, ShippingRepository shipping) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(SignedInAuthStub.new),
        appSettingsProvider.overrideWith(() => SettingsStub('en')),
        cartProvider.overrideWith(CartStub.new),
        addressRepositoryProvider.overrideWithValue(AddressRepositoryStub()),
        shippingRepositoryProvider.overrideWithValue(shipping),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CheckoutScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _ShippingRepositoryFake implements ShippingRepository {
  _ShippingRepositoryFake(this.shippingSatang);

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
        ),
      ],
      shippingSatang: shippingSatang,
    );
  }
}
