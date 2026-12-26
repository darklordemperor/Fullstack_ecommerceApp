import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/domain/repositories/auth_repository.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/seller_apply_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  testWidgets('routes to home after seller application succeeds', (WidgetTester tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await _pumpSellerApply(tester, verified: true);

    await tester.enterText(find.byType(TextField).at(0), 'Demo Shop');
    await tester.enterText(find.byType(TextField).at(1), 'Bangkok');
    await tester.enterText(find.byType(TextField).at(2), '1234567890');
    await tester.tap(find.text('Submit'));
    await tester.pumpUntilSettled();

    expect(find.text('Home Screen'), findsOneWidget);
  });

  testWidgets('asks an unverified user to verify their email first', (WidgetTester tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await _pumpSellerApply(tester, verified: false);

    expect(find.text('Verify your email before applying as a seller.'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.sellerApplyVerifyEmailButton), findsOneWidget);
    final submit = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Submit'));
    expect(submit.onPressed, isNull);
  });
}

class _SignedIn extends Auth {
  _SignedIn({required this.verified});

  final bool verified;

  @override
  AuthState build() => Authenticated(
    UserModel(
      id: 'u1',
      name: 'Test',
      lastname: 'User',
      age: 28,
      gender: 'Other',
      email: 'test@example.com',
      role: const ['customer'],
      emailVerified: verified,
    ),
  );
}

Future<void> _pumpSellerApply(WidgetTester tester, {required bool verified}) async {
  final router = GoRouter(
    initialLocation: const SellerApplyRoute().location,
    routes: [
      GoRoute(path: '/seller-apply', builder: (_, _) => const SellerApplyScreen()),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('Home Screen')),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const Scaffold(body: Text('Profile Screen')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(_SellerApplyRepository()),
        authProvider.overrideWith(() => _SignedIn(verified: verified)),
      ],
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

class _SellerApplyRepository implements AuthRepository {
  @override
  Future<void> applySeller(String shopName, String shopLocation, String taxPayerNumber) async {}

  @override
  Future<UserModel> me() async {
    return const UserModel(
      id: 'u1',
      name: 'Test',
      lastname: 'User',
      age: 28,
      gender: 'Other',
      email: 'test@example.com',
      role: ['customer'],
      sellerStatus: 'pending',
    );
  }

  @override
  Future<({String token, String refreshToken, UserModel user})> login(
    String email,
    String password, {
    String? twoFactorCode,
  }) => throw UnimplementedError();

  @override
  Future<UserModel> register(Map<String, dynamic> body) => throw UnimplementedError();

  @override
  Future<UserModel> updateProfile(Map<String, dynamic> body) => throw UnimplementedError();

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
