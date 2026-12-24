import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_target.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/stock_alert_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/stock_alert_button.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';
import 'helpers/stock_alert_fakes.dart';

void main() {
  Future<void> pumpButton(WidgetTester tester, FakeStockAlertRepository repository) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [stockAlertRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StockAlertButton(productId: 'p1', productName: 'Mug'),
          ),
        ),
      ),
    );
    await tester.pumpUntilSettled();
  }

  testWidgets('a seller sets a limit, changes it and switches it off', (tester) async {
    final repository = FakeStockAlertRepository();
    await pumpButton(tester, repository);

    await tester.tap(find.text('Set a low-stock alert'));
    await tester.pumpUntilSettled();
    await tester.enterText(find.byKey(AppWidgetKeys.stockAlertField), '0');
    await tester.tap(find.byKey(AppWidgetKeys.stockAlertSave));
    await tester.pumpUntilSettled();
    expect(find.text('Enter a number from 1 to 9999.'), findsOneWidget);
    expect(find.text('Turn off'), findsNothing);

    await tester.enterText(find.byKey(AppWidgetKeys.stockAlertField), '3');
    await tester.tap(find.byKey(AppWidgetKeys.stockAlertSave));
    await tester.pumpUntilSettled();
    expect(repository.saved, {'p1': 3});
    expect(find.text('Alert at 3 or fewer'), findsOneWidget);

    await tester.tap(find.text('Alert at 3 or fewer'));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Turn off'));
    await tester.pumpUntilSettled();
    expect(repository.saved, isEmpty);
    expect(find.text('Set a low-stock alert'), findsOneWidget);
  });

  testWidgets('a refused limit keeps the old one and says so', (tester) async {
    final repository = FakeStockAlertRepository({'p1': 5})..failure = Exception('down');
    await pumpButton(tester, repository);
    await tester.tap(find.text('Alert at 5 or fewer'));
    await tester.pumpUntilSettled();
    await tester.enterText(find.byKey(AppWidgetKeys.stockAlertField), '9');
    await tester.tap(find.byKey(AppWidgetKeys.stockAlertSave));
    await tester.pumpUntilSettled();
    expect(find.text('Alert at 5 or fewer'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  test('the notice is worded in the app language and opens the product form', () {
    const data = {'type': 'low_stock', 'product_id': 'p1', 'product_name': 'Mug', 'left': 'M 2'};
    final notice = AppNotificationModel.fromJson(const {
      'id': 'n1',
      'type': 'low_stock',
      'title': 'Low stock',
      'body': 'Mug: M 2 left.',
      'data': data,
    });
    expect(notificationText(lookupAppLocalizations(const Locale('th')), notice), (
      'สต็อกใกล้หมด',
      'Mug เหลือ M 2',
    ));
    expect(notice.lowStockProductId, 'p1');
    expect(notice.productIdToOpen, isNull);
    expect(PushTarget.fromData(data), const LowStockPushTarget('p1'));
  });
}
