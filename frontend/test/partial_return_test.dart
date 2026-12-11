import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';
import 'package:ecommerce_frontend/features/returns/presentation/widgets/return_widgets.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

final _order = OrderModel.fromJson({
  'id': 'o1',
  'status': 'delivered',
  'payment_status': 'paid',
  'total_satang': 25000,
  'refunded_satang': 10000,
  'items': [
    {'product_id': 'lamp', 'name': 'Lamp', 'quantity': 2, 'price_satang': 10000},
    {
      'product_id': 'shirt',
      'variant_id': 'm',
      'variant_name': 'M',
      'name': 'Shirt',
      'quantity': 1,
      'price_satang': 5000,
    },
  ],
});

Future<List<ReturnDraft?>> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final drafts = <ReturnDraft?>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub('en')),
        customerOrderProvider('o1').overrideWithBuild((ref, notifier) async => _order),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Consumer(
          builder: (context, ref, _) {
            ref.watch(customerOrderProvider('o1'));
            return Scaffold(
              body: TextButton(
                onPressed: () async => drafts.add(await ReturnRequestDialog.show(context, 'o1')),
                child: const Text('open'),
              ),
            );
          },
        ),
      ),
    ),
  );
  await tester.pumpUntilSettled();
  await tester.tap(find.text('open'));
  await tester.pumpUntilSettled();
  return drafts;
}

void main() {
  test('order lines keep their ids and a partial refund shows on the order', () {
    expect(_order.items.first.productId, 'lamp');
    expect(_order.items.last.variantId, 'm');
    expect(_order.refundedSatang, 10000);

    final request = ReturnRequestModel.fromJson({
      'id': 'r1',
      'kind': 'refund',
      'reason': 'damaged',
      'status': 'requested',
      'partial': true,
      'refund_satang': 10000,
      'items': [
        {'name': 'Lamp', 'quantity': 1, 'price_satang': 10000},
        {'name': 'Shirt', 'variant_name': 'M', 'quantity': 1, 'price_satang': 5000},
      ],
    });
    expect(request.partial, isTrue);
    expect(request.refundSatang, 10000);
    expect([for (final item in request.items) item.label], ['1 × Lamp', '1 × Shirt (M)']);
    expect(const ReturnItemChoice(productId: 'shirt', variantId: 'm', quantity: 1).toJson(), {
      'product_id': 'shirt',
      'variant_id': 'm',
      'quantity': 1,
    });
  });

  testWidgets('every unit picked returns the whole order', (tester) async {
    final drafts = await _open(tester);
    expect(find.text('Lamp'), findsOneWidget);
    expect(find.text('Shirt (M)'), findsOneWidget);
    expect(find.text('2 of 2'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.returnSubmit));
    await tester.pumpUntilSettled();
    expect(drafts.single?.items, isEmpty);
  });

  testWidgets('one of two lamps and no shirt is a partial return', (tester) async {
    final drafts = await _open(tester);
    await tester.tap(find.byKey(AppWidgetKeys.returnLineFewer(0)));
    await tester.pump();
    expect(find.text('1 of 2'), findsOneWidget);
    await tester.tap(find.byKey(AppWidgetKeys.returnLine(1)));
    await tester.pump();

    await tester.tap(find.byKey(AppWidgetKeys.returnSubmit));
    await tester.pumpUntilSettled();
    final items = drafts.single!.items;
    expect(
      [for (final item in items) item.toJson()],
      [
        {'product_id': 'lamp', 'variant_id': '', 'quantity': 1},
      ],
    );
  });

  testWidgets('nothing picked asks for at least one item', (tester) async {
    final drafts = await _open(tester);
    await tester.tap(find.byKey(AppWidgetKeys.returnLine(0)));
    await tester.tap(find.byKey(AppWidgetKeys.returnLine(1)));
    await tester.pump();
    await tester.tap(find.byKey(AppWidgetKeys.returnSubmit));
    await tester.pump();
    expect(find.text('Choose at least one item to return.'), findsOneWidget);
    expect(drafts, isEmpty);
  });
}
