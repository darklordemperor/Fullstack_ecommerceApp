import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/storage/session_token_datasource.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'customer authenticates against the real backend and logs out',
    (tester) async {
      const storage = FlutterSecureStorage();
      await storage.deleteAll();
      addTearDown(storage.deleteAll);

      await tester.pumpWidget(const ProviderScope(child: ShopApp()));
      await _pumpUntilFound(tester, find.byKey(AppWidgetKeys.loginSubmitButton));

      await tester.enterText(
        find.byKey(AppWidgetKeys.loginEmailField),
        'test@example.com',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.loginPasswordField),
        'abc12345',
      );
      await tester.tap(find.byKey(AppWidgetKeys.loginSubmitButton));
      await _pumpUntilFound(tester, find.byKey(AppWidgetKeys.homeScreen));

      final token = await storage.read(key: StorageKeys.token);
      expect(token, isNotNull);
      expect(token, isNotEmpty);

      final verificationClient = Dio(
        BaseOptions(
          baseUrl: ApiConstants.baseUrl,
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      addTearDown(verificationClient.close);
      final meResponse = await verificationClient.get<Object?>('/users/me');
      final me = apiPayload<Map<String, dynamic>>(meResponse);
      expect(me['email'], 'test@example.com');
      expect((me['role'] as List<dynamic>).cast<String>(), contains('customer'));

      await tester.tap(find.byKey(AppWidgetKeys.navAccountTab));
      // Seeded accounts carry the consents registration records, so the
      // profile does not ask them to review the current policy.
      await _pumpUntilFound(tester, find.byType(ProfileScreen));
      // The account hub lists shopping, chats and preferences first, so the
      // lazy list builds the edit button only once it is scrolled near.
      final profileScrollable = find
          .descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable))
          .first;
      await _pumpUntilFound(tester, profileScrollable);
      await tester.scrollUntilVisible(
        find.byKey(AppWidgetKeys.profileEditButton),
        200,
        scrollable: profileScrollable,
      );
      expect(find.byKey(AppWidgetKeys.profilePrivacyBanner), findsNothing);
      // Logout sits below the account actions; the lazy list builds it only
      // once it is scrolled near.
      final logout = find.byKey(AppWidgetKeys.profileLogoutButton);
      await tester.scrollUntilVisible(
        logout,
        200,
        scrollable: find
            .descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable))
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(logout);
      await _pumpUntilFound(tester, find.byKey(AppWidgetKeys.loginSubmitButton));
      expect(await storage.read(key: StorageKeys.token), isNull);
      expect(await storage.read(key: StorageKeys.refreshToken), isNull);
    },
    tags: ['integration', 'real-backend'],
  );
}

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int maxPumps = 160,
}) async {
  for (var pump = 0; pump < maxPumps; pump++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 300));
      return;
    }
  }
  fail('Timed out waiting for the expected widget.');
}
