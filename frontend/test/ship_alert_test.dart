import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_target.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/ship_by_line.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:ecommerce_frontend/l10n/app_localizations_en.dart';
import 'package:ecommerce_frontend/l10n/app_localizations_th.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('the day to ship shows only while the order waits for it', () {
    OrderModel order(String status) =>
        .fromJson({'id': '1', 'status': status, 'ship_by': '2027-01-05'});
    expect(order('paid').shipByToShow, DateTime(2027, 1, 5));
    expect(order('processing').shipByToShow, DateTime(2027, 1, 5));
    expect(order('shipped').shipByToShow, isNull);
    expect(OrderModel.fromJson({'id': '1', 'status': 'paid'}).shipByToShow, isNull);
  });

  testWidgets('a day that is over stands out', (tester) async {
    Future<Text> line(DateTime day) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ShipByLine(day: day)),
        ),
      );
      return tester.widget<Text>(find.byType(Text));
    }

    final late = await line(DateTime(2020, 1, 5));
    expect(late.data, startsWith('Should have been shipped by'));
    expect(late.style?.color, isNotNull);
    final now = DateTime.now();
    final today = await line(DateTime(now.year, now.month, now.day));
    expect(today.data, startsWith('Ship by'));
    expect(today.style?.color, isNull);
  });

  test('the shop and the customer read the alerts in their language', () {
    final due = AppNotificationModel.fromJson({
      'type': 'ship_due',
      'data': {'orders': '3'},
    });
    final (_, dueBody) = notificationText(AppLocalizationsEn(), due);
    expect(dueBody, '3 orders should be shipped by today.');
    final late = AppNotificationModel.fromJson({
      'type': 'order_late',
      'data': {'order_id': 'o1', 'order_number': '01234567', 'shop': 'Lamp Shop'},
    });
    final (_, lateBody) = notificationText(AppLocalizationsTh(), late);
    expect(lateBody, 'Lamp Shop ยังไม่ได้ส่งคำสั่งซื้อ #01234567 คุณสอบถามร้านทางแชทได้');
  });

  test('tapping the push about a late order opens the order', () {
    expect(
      PushTarget.fromData(const {'type': 'order_late', 'order_id': 'o1'}),
      const OrderPushTarget('o1'),
    );
    expect(
      PushTarget.fromData(const {'type': 'ship_due', 'orders': '2'}),
      isA<NotificationsPushTarget>(),
    );
  });
}
