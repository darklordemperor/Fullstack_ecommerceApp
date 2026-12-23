import 'package:dio/dio.dart';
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

  testWidgets('an account with two-step sign-in is asked for its code', (tester) async {
    final auth = await _pumpLogin(tester, const Unauthenticated());
    auth.answers.addAll(['two_factor_required', 'two_factor_invalid']);
    await tester.enterText(find.byKey(AppWidgetKeys.loginEmailField), 'admin@example.com');
    await tester.enterText(find.byKey(AppWidgetKeys.loginPasswordField), 'abc12345');
    expect(find.byKey(AppWidgetKeys.loginTwoFactorField), findsNothing);

    await tester.tap(find.byKey(AppWidgetKeys.loginSubmitButton));
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byKey(AppWidgetKeys.loginTwoFactorField), '123456');
    await tester.ensureVisible(find.byKey(AppWidgetKeys.loginSubmitButton));
    await tester.tap(find.byKey(AppWidgetKeys.loginSubmitButton));
    await tester.pump();

    expect(auth.codes, [null, '123456']);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('123456'), findsNothing, reason: 'a refused code is cleared');
  });
}

Future<_AuthStub> _pumpLogin(WidgetTester tester, AuthState state) async {
  final auth = _AuthStub(state);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authProvider.overrideWith(() => auth)],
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
  return auth;
}

class _AuthStub extends Auth {
  _AuthStub(this.initial);

  final AuthState initial;
  final List<String> answers = [];
  final List<String?> codes = [];

  @override
  AuthState build() => initial;

  @override
  Future<void> login(String email, String password, {String? twoFactorCode}) async {
    codes.add(twoFactorCode);
    final request = RequestOptions(path: '/auth/login');
    throw DioException(
      requestOptions: request,
      type: .badResponse,
      response: Response(requestOptions: request, data: {'code': answers.removeAt(0)}),
    );
  }
}
