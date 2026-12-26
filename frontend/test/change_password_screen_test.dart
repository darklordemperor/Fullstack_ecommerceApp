import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/storage/session_token_datasource.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/password_policy.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/domain/repositories/auth_repository.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  group('PasswordPolicy', () {
    test('mirrors the backend rule', () {
      const valid = ['abc12345', 'Str0ng-Pass!', 'my pass 2026', 'รหัสผ่าน12'];
      const invalid = ['abc1234', 'onlyletters', '1234567890', ''];
      for (final password in valid) {
        expect(PasswordPolicy.isValid(password), isTrue, reason: password);
      }
      for (final password in invalid) {
        expect(PasswordPolicy.isValid(password), isFalse, reason: password);
      }
      expect(PasswordPolicy.isValid('${'a' * 71}1'), isTrue, reason: '72 bytes');
      expect(PasswordPolicy.isValid('${'a' * 72}1'), isFalse, reason: '73 bytes');
    });
  });

  group('ChangePasswordScreen', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    testWidgets('validates locally before calling the API', (tester) async {
      final repository = _ChangePasswordRepository();
      await _pumpFromProfile(tester, repository);

      await _fill(tester, current: 'abc12345', next: 'onlyletters', confirm: 'different1');
      await _tapSubmit(tester);

      expect(
        find.text('Use at least 8 characters, including a letter and a number'),
        findsOneWidget,
      );
      expect(find.text('Passwords must match'), findsOneWidget);
      expect(repository.calls, 0);
    });

    testWidgets('shows the server current-password error on its field', (tester) async {
      final repository = _ChangePasswordRepository(
        failure: _validationError({'current_password': 'current password is incorrect'}),
      );
      await _pumpFromProfile(tester, repository);

      await _fill(tester, current: 'wrong-pass1', next: 'N3w-Password', confirm: 'N3w-Password');
      await _tapSubmit(tester);

      expect(repository.calls, 1);
      expect(find.text('Current password is incorrect'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      // Editing the field clears the server error.
      await tester.enterText(find.byKey(AppWidgetKeys.changePasswordCurrentField), 'abc12345');
      await tester.pump();
      expect(find.text('Current password is incorrect'), findsNothing);
    });

    testWidgets('stores the new tokens and returns to the previous page', (tester) async {
      final repository = _ChangePasswordRepository();
      await _pumpFromProfile(tester, repository);

      await _fill(tester, current: 'abc12345', next: 'N3w-Password', confirm: 'N3w-Password');
      await _tapSubmit(tester);

      expect(repository.calls, 1);
      expect(repository.lastNewPassword, 'N3w-Password');
      expect(find.text('Profile stub'), findsOneWidget);
      expect(find.text('Password changed. Other devices have been signed out.'), findsOneWidget);
      const storage = FlutterSecureStorage();
      expect(await storage.read(key: StorageKeys.token), 'rotated-access');
      expect(await storage.read(key: StorageKeys.refreshToken), 'rotated-refresh');
    });

    testWidgets('fits a 320px phone in Thai at 200% text', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pumpFromProfile(
        tester,
        _ChangePasswordRepository(),
        locale: const Locale('th'),
        textScale: 2,
      );

      await _fill(tester, current: '', next: 'short', confirm: 'x');
      await _tapSubmit(tester);

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('กรุณากรอกรหัสผ่านปัจจุบัน'),
        -120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('กรุณากรอกรหัสผ่านปัจจุบัน'), findsOneWidget);
    });
  });
}

Future<void> _pumpFromProfile(
  WidgetTester tester,
  AuthRepository repository, {
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => const ChangePasswordRoute().push<void>(context),
              child: const Text('Profile stub'),
            ),
          ),
        ),
      ),
      $changePasswordRoute,
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp.router(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpUntilSettled();
  await tester.tap(find.text('Profile stub'));
  await tester.pumpUntilSettled();
}

Future<void> _fill(
  WidgetTester tester, {
  required String current,
  required String next,
  required String confirm,
}) async {
  // Small viewports with large text build the lower fields only once scrolled.
  Future<void> enter(Key key, String text) async {
    final field = find.byKey(key);
    await tester.scrollUntilVisible(field, 120, scrollable: find.byType(Scrollable).first);
    await tester.enterText(field, text);
  }

  await enter(AppWidgetKeys.changePasswordCurrentField, current);
  await enter(AppWidgetKeys.changePasswordNewField, next);
  await enter(AppWidgetKeys.changePasswordConfirmField, confirm);
  await tester.pump();
}

Future<void> _tapSubmit(WidgetTester tester) async {
  final button = find.byKey(AppWidgetKeys.changePasswordSubmitButton);
  await tester.scrollUntilVisible(button, 120, scrollable: find.byType(Scrollable).first);
  await tester.tap(button);
  await tester.pumpUntilSettled();
}

DioException _validationError(Map<String, String> fields) {
  final options = RequestOptions(path: '/users/me/password');
  return .badResponse(
    statusCode: 400,
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: 400,
      data: {'error': fields, 'code': 'validation_error'},
    ),
  );
}

class _ChangePasswordRepository implements AuthRepository {
  _ChangePasswordRepository({this.failure});

  final DioException? failure;
  int calls = 0;
  String? lastNewPassword;

  @override
  Future<({String token, String refreshToken, UserModel user})> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    calls++;
    lastNewPassword = newPassword;
    if (failure case final error?) throw error;
    return (token: 'rotated-access', refreshToken: 'rotated-refresh', user: _user);
  }

  @override
  Future<UserModel> me() async => _user;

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
  Future<void> applySeller(String shopName, String shopLocation, String taxPayerNumber) =>
      throw UnimplementedError();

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

const _user = UserModel(
  id: 'u1',
  name: 'Test',
  lastname: 'User',
  age: 28,
  gender: 'Other',
  email: 'test@example.com',
  role: ['customer'],
);
