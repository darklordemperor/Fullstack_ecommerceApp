import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/login_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Signing out (account deleted, session expired) sets the message first;
  // the router then opens a new login screen. Only listening for changes
  // missed it, so the user never saw why they were signed out.
  testWidgets('a message set before the login screen opens is shown', (tester) async {
    await _pumpLogin(tester, const Unauthenticated(signOutReason: .accountDeleted));
    expect(
      find.descendant(
        of: find.byKey(AppWidgetKeys.loginSignedOutMessage),
        matching: find.text('Your account was deleted.'),
      ),
      findsOneWidget,
    );
    // It stays on the form instead of timing out like a snackbar.
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('Your account was deleted.'), findsOneWidget);
  });

  testWidgets('no message is shown for a plain signed-out start', (tester) async {
    await _pumpLogin(tester, const Unauthenticated());
    expect(find.byKey(AppWidgetKeys.loginSignedOutMessage), findsNothing);
  });
}

Future<void> _pumpLogin(WidgetTester tester, AuthState state) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authProvider.overrideWith(() => _AuthStub(state))],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LoginScreen(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

class _AuthStub extends Auth {
  _AuthStub(this.initial);

  final AuthState initial;

  @override
  AuthState build() => initial;
}
