import 'dart:convert';
import 'dart:typed_data';

import 'package:ecommerce_frontend/core/files/text_file_picker.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/order_shipping.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/ship_orders_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/ship_orders_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/ship_orders_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  testWidgets('typed numbers are checked first, then shipped', (tester) async {
    final orders = _Orders();
    await _pump(tester, orders);

    expect(find.text('Enter carrier and numbers'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Carrier'), 'Kerry');
    await tester.enterText(find.byKey(AppWidgetKeys.shipOrderNumber('order-1')), ' TH-1 ');
    await tester.pump();
    await tester.tap(find.byKey(AppWidgetKeys.shipOrdersCheck));
    await tester.pumpUntilSettled();
    expect(orders.sent, ['order-1 Kerry TH-1 check']);
    expect(find.text('1 order ready, not shipped yet'), findsOneWidget);

    await tester.tap(find.text('Back to the list'));
    await tester.pumpUntilSettled();
    expect(find.text(' TH-1 '), findsOneWidget, reason: 'what was typed is still there');
    await tester.tap(find.byKey(AppWidgetKeys.shipOrdersCheck));
    await tester.pumpUntilSettled();

    await tester.tap(find.byKey(AppWidgetKeys.shipOrdersConfirm));
    await tester.pumpUntilSettled();
    expect(orders.sent.last, 'order-1 Kerry TH-1 ship');
    expect(find.text('1 order shipped'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.shipOrdersConfirm), findsNothing);
  });

  testWidgets('a file shows its problems before anything is shipped', (tester) async {
    final orders = _Orders();
    await _pump(tester, orders);
    await tester.tap(find.text('Choose the edited file'));
    await tester.pumpUntilSettled();

    expect(orders.sent, ['filled in check']);
    expect(find.text('1 order has a problem and stays as it is.'), findsOneWidget);
    expect(find.textContaining('already shipped'), findsOneWidget);
    expect(find.textContaining('Line 3'), findsOneWidget);
    expect(find.text('Ship 1 order'), findsOneWidget);
  });

  testWidgets('fits in Thai at 200% text on a narrow phone', (tester) async {
    await _pump(tester, _Orders(), size: const Size(320, 640), language: 'th', textScale: 2);
    await tester.ensureVisible(find.text('เลือกไฟล์ที่แก้แล้ว'));
    await tester.pump();
    await tester.tap(find.text('เลือกไฟล์ที่แก้แล้ว'));
    await tester.pumpUntilSettled();
    expect(find.text('จัดส่ง 1 คำสั่งซื้อ'), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  _Orders orders, {
  Size size = const Size(800, 1200),
  String language = 'en',
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub(language)),
        shipOrdersRepositoryProvider.overrideWithValue(orders),
        parcelCarriersProvider.overrideWith((ref) async => const []),
        textFilePickerProvider.overrideWithValue(const _Picker()),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
        home: const ShipOrdersScreen(),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

class _Orders implements ShipOrdersRepository {
  final sent = <String>[];

  @override
  Future<List<OrderToShip>> waiting() async => const [
    OrderToShip(id: 'order-1', recipient: 'Somchai', products: '2 x Mug'),
    OrderToShip(id: 'order-2', recipient: 'Malee', products: '1 x Lamp'),
  ];

  @override
  Future<Uint8List> download() async => utf8.encode('orders');

  @override
  Future<ShipOrdersResult> sendFile(String csv, {required bool checkOnly}) async {
    sent.add('$csv ${checkOnly ? 'check' : 'ship'}');
    return _result(checkOnly: checkOnly, refused: true);
  }

  @override
  Future<ShipOrdersResult> sendParcels(List<ShipParcel> parcels, {required bool checkOnly}) async {
    for (final parcel in parcels) {
      final words = [parcel.orderId, parcel.carrier, parcel.trackingNumber];
      sent.add('${words.join(' ')} ${checkOnly ? 'check' : 'ship'}');
    }
    return _result(checkOnly: checkOnly);
  }

  ShipOrdersResult _result({required bool checkOnly, bool refused = false}) => .fromJson({
    'dry_run': checkOnly,
    'shipped': checkOnly ? 0 : 1,
    'orders': [
      {
        'row': 2,
        'order_id': 'order-1',
        'recipient': 'Somchai',
        'carrier': 'Kerry',
        'tracking_number': 'TH-1',
      },
    ],
    'errors': [
      if (refused) {'row': 3, 'column': 'order_id', 'code': 'not_waiting', 'value': 'order-2'},
    ],
  });
}

class _Picker implements TextFilePicker {
  const _Picker();

  @override
  Future<String?> pickCsv() async => 'filled in';
}
