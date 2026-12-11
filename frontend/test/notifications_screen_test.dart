import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  // Found on the native Android journey: the session keeps the list, so a
  // back-in-stock alert written after it loaded never showed.
  testWidgets('opening the inbox shows notifications written since it loaded', (tester) async {
    var fetches = 0;
    final container = ProviderContainer(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub('en')),
        notificationsProvider.overrideWith((ref) async {
          fetches++;
          return NotificationPageModel(
            items: [
              if (fetches > 1)
                AppNotificationModel(
                  id: 'n1',
                  type: 'back_in_stock',
                  title: 'Back in stock',
                  body: 'Desk lamp is available again.',
                  data: const {'product_id': 'p1'},
                  readAt: null,
                  createdAt: .utc(2026, 12, 7),
                ),
            ],
            meta: .empty,
            unreadCount: fetches > 1 ? 1 : 0,
          );
        }),
      ],
    );
    addTearDown(container.dispose);
    // The home bell loaded the list earlier in the session.
    await container.read(notificationsProvider.future);
    expect(fetches, 1);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NotificationsScreen(),
        ),
      ),
    );
    await tester.pumpUntilSettled();

    expect(fetches, 2);
    expect(find.text('Desk lamp is available again.'), findsOneWidget);
  });
}
