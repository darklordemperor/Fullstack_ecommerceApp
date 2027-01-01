import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a cart reminder is worded in both languages and opens no product', (tester) async {
    AppNotificationModel reminder(String more) => .fromJson({
      'type': 'cart_reminder',
      'title': 'Still thinking it over?',
      'body': 'server text',
      'data': {'product_id': 'p1', 'product_name': 'Mug', 'more': more},
    });
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final th = await AppLocalizations.delegate.load(const Locale('th'));

    expect(notificationText(en, reminder('0')), (
      'Still thinking it over?',
      'Mug is still in your cart.',
    ));
    final (_, several) = notificationText(en, reminder('2'));
    expect(several, 'Mug and 2 more are still in your cart.');
    expect(notificationText(th, reminder('2')), (
      'ยังสนใจอยู่ไหม',
      'Mug และสินค้าอีก 2 รายการยังอยู่ในตะกร้าของคุณ',
    ));
    // Tapping it opens the cart, not the one product it names.
    expect(reminder('0').productIdToOpen, isNull);
  });
}
