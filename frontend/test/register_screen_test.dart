import 'package:ecommerce_frontend/core/router/app_router.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/domain/repositories/auth_repository.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/register_screen.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/scroll_helpers.dart';
import 'helpers/settle.dart';

void main() {
  testWidgets('register screen offers gallery and camera profile photo upload', (
    WidgetTester tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RegisterScreen(),
        ),
      ),
    );

    expect(find.text('Profile photo'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
  });

  testWidgets('age field accepts only digits while typing', (WidgetTester tester) async {
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RegisterScreen(),
        ),
      ),
    );

    await tester.enterText(find.widgetWithText(TextFormField, 'Age'), '12a3b');

    expect(find.widgetWithText(TextFormField, '123'), findsOneWidget);
  });

  testWidgets('age field is limited to three digits', (WidgetTester tester) async {
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RegisterScreen(),
        ),
      ),
    );

    await tester.enterText(find.widgetWithText(TextFormField, 'Age'), '1234');

    expect(find.widgetWithText(TextFormField, '123'), findsOneWidget);
  });
  testWidgets('registration requires the privacy policy and sends the consent choices', (
    WidgetTester tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    final repository = _RegisterRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            initialLocation: const RegisterRoute().location,
            routes: [
              GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
              GoRoute(path: '/home', builder: (_, _) => const Text('home')),
              // Sign-in flows continue through the splash route, whose redirect
              // sends a signed-in customer on to the validated next page.
              GoRoute(
                path: '/splash',
                redirect: (_, state) => postLoginLocation(state.uri.queryParameters['next']),
              ),
              $privacyPolicyRoute,
            ],
          ),
        ),
      ),
    );
    await tester.pumpUntilSettled();

    for (final (label, value) in [
      ('Name', 'Ada'),
      ('Lastname', 'Lovelace'),
      ('Age', '30'),
      ('Delivery address', 'Bangkok'),
      ('Email', 'ada@example.com'),
      ('Password', 'abc12345'),
      ('Confirm Password', 'abc12345'),
    ]) {
      final field = find.widgetWithText(TextFormField, label);
      await revealInList(tester, field);
      await tester.enterText(field, value);
    }
    final submit = find.widgetWithText(ElevatedButton, 'Create account');
    await tapInList(tester, submit);

    expect(find.text('Accept the privacy policy to create an account'), findsOneWidget);
    expect(repository.bodies, isEmpty);

    await tapInList(tester, find.byKey(AppWidgetKeys.registerPrivacyPolicyLink));
    expect(find.text('Version $privacyPolicyVersion'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpUntilSettled();

    await tapInList(tester, find.byKey(AppWidgetKeys.registerPrivacyCheckbox));
    await tapInList(tester, find.byKey(AppWidgetKeys.registerMarketingCheckbox));
    await tapInList(tester, submit);

    expect(repository.bodies, hasLength(1));
    expect(repository.bodies.single, containsPair('accept_privacy_policy', true));
    expect(repository.bodies.single, containsPair('privacy_policy_version', privacyPolicyVersion));
    expect(repository.bodies.single, containsPair('marketing_opt_in', true));
    expect(find.text('home'), findsOneWidget);
  });
}

class _RegisterRepository implements AuthRepository {
  final List<Map<String, dynamic>> bodies = [];

  static const _user = UserModel(
    id: 'u1',
    name: 'Ada',
    lastname: 'Lovelace',
    age: 30,
    gender: 'Other',
    email: 'ada@example.com',
    role: ['customer'],
  );

  @override
  Future<UserModel> register(Map<String, dynamic> body) async {
    bodies.add(body);
    return _user;
  }

  @override
  Future<({String token, String refreshToken, UserModel user})> login(
    String e,
    String p, {
    String? twoFactorCode,
  }) async => (token: 'token', refreshToken: 'refresh', user: _user);

  @override
  Future<UserModel> me() => throw UnimplementedError();

  @override
  Future<UserModel> updateProfile(Map<String, dynamic> body) => throw UnimplementedError();

  @override
  Future<void> applySeller(String shopName, String shopLocation, String taxPayerNumber) =>
      throw UnimplementedError();

  @override
  Future<({String token, String refreshToken, UserModel user})> changePassword(
    String currentPassword,
    String newPassword,
  ) => throw UnimplementedError();

  @override
  Future<void> requestPasswordReset(String email) => throw UnimplementedError();

  @override
  Future<void> resetPassword(String email, String code, String newPassword) =>
      throw UnimplementedError();

  @override
  Future<void> requestEmailVerification() => throw UnimplementedError();

  @override
  Future<UserModel> verifyEmail(String code) => throw UnimplementedError();

  @override
  Future<void> deleteAccount(String password) => throw UnimplementedError();

  @override
  Future<void> logout(String refreshToken) => throw UnimplementedError();

  @override
  Future<void> requestEmailChange(String newEmail, String password) => throw UnimplementedError();

  @override
  Future<UserModel> confirmEmailChange(String code) => throw UnimplementedError();
}
