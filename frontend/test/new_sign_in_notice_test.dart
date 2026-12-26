import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations_en.dart';
import 'package:ecommerce_frontend/l10n/app_localizations_th.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a new sign-in is worded in the app language, with the device if known', () {
    AppNotificationModel notice(String device) => .fromJson({
      'id': 'n1',
      'type': 'new_sign_in',
      'title': 'server title',
      'body': 'server body',
      'data': {'device': device},
      'created_at': '2026-12-25T05:00:00Z',
    });
    final (title, body) = notificationText(AppLocalizationsEn(), notice('Pixel 10'));
    expect(title, 'New sign-in to your account');
    expect(body, startsWith('Signed in on Pixel 10.'));
    final (_, unknown) = notificationText(AppLocalizationsEn(), notice(''));
    expect(unknown, contains('an unknown device'));
    final (_, thaiBody) = notificationText(AppLocalizationsTh(), notice('Pixel 10'));
    expect(thaiBody, contains('Pixel 10'));
  });
}
