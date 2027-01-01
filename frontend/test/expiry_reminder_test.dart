import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_target.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(initializeDateFormatting);

  test('reminders of what expires are worded in both languages', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final th = await AppLocalizations.delegate.load(const Locale('th'));
    AppNotificationModel item(String type, Map<String, String> data) =>
        .fromJson({'type': type, 'title': 'server', 'body': 'server', 'data': data});

    final points = item('points_expiring', {'points': '25', 'day': '2027-01-11'});
    expect(notificationText(en, points), (
      'Points about to expire',
      '25 of your points expire soon, the first on January 11, 2027.',
    ));
    final (_, thai) = notificationText(th, points);
    expect(thai, startsWith('คะแนนของคุณ 25 คะแนนใกล้หมดอายุ'));

    AppNotificationModel voucher(String more) => item('vouchers_expiring', {
      'code': 'SAVE10',
      'shop': 'Demo',
      'day': '2027-01-02',
      'more': more,
    });
    final (_, one) = notificationText(en, voucher('0'));
    expect(one, 'SAVE10 from Demo ends on January 2, 2027.');
    final (_, several) = notificationText(en, voucher('3'));
    expect(several, 'SAVE10 from Demo ends on January 2, 2027, and 3 more end soon.');
  });

  test('a tapped push opens the points or the saved vouchers', () {
    expect(PushTarget.fromData(const {'type': 'points_expiring'}), isA<PointsPushTarget>());
    expect(PushTarget.fromData(const {'type': 'vouchers_expiring'}), isA<VouchersPushTarget>());
  });
}
