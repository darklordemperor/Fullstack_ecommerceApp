import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/storage/session_token_datasource.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_visuals.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/sign_out_reason.dart';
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
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      StorageKeys.token: _jwt(),
      StorageKeys.refreshToken: 'refresh-token',
    });
  });

  testWidgets('needs the password and an explicit confirmation', (tester) async {
    final repository = _DeletionRepository();
    await _pump(tester, repository);

    final submit = find.byKey(AppWidgetKeys.deleteAccountSubmitButton);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await _confirm(tester);
    expect(
      find.descendant(
        of: submit,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).gradient == AppVisuals.light.dangerGradient,
        ),
      ),
      findsOneWidget,
      reason: 'deleting is styled as a destructive action, not the brand gradient',
    );
    await _tapSubmit(tester);

    expect(find.text('Enter your current password'), findsOneWidget);
    expect(repository.passwords, isEmpty);
  });

  testWidgets('deletes the account, clears tokens and ends the session', (tester) async {
    final repository = _DeletionRepository();
    final container = await _pump(tester, repository);

    await tester.enterText(find.byKey(AppWidgetKeys.deleteAccountPasswordField), 'abc12345');
    await _confirm(tester);
    await _tapSubmit(tester);

    expect(repository.passwords, ['abc12345']);
    final state = container.read(authProvider);
    expect(state, isA<Unauthenticated>());
    expect(state.signOutReason, SignOutReason.accountDeleted);
    const storage = FlutterSecureStorage();
    expect(await storage.read(key: StorageKeys.token), isNull);
    expect(await storage.read(key: StorageKeys.refreshToken), isNull);
  });

  testWidgets('explains why the API refused', (tester) async {
    final cases = {
      _error(400, 'validation_error'): 'Password is incorrect',
      _error(409, 'account_has_open_activity'):
          'Finish or cancel open orders and refund requests first.',
      _error(409, 'seller_account_deletion'):
          'Seller accounts are closed through support. Please contact us.',
    };
    for (final MapEntry(key: failure, value: message) in cases.entries) {
      final repository = _DeletionRepository()..failure = failure;
      final container = await _pump(tester, repository);
      await tester.enterText(find.byKey(AppWidgetKeys.deleteAccountPasswordField), 'abc12345');
      await _confirm(tester);
      await _tapSubmit(tester);

      expect(find.text(message), findsOneWidget, reason: message);
      expect(container.read(authProvider), isA<Authenticated>(), reason: 'session is kept');
    }
  });

  testWidgets('fits a 320px phone in Thai at 200% text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, _DeletionRepository(), locale: const Locale('th'), textScale: 2);
    await _confirm(tester);
    await _tapSubmit(tester);
    expect(tester.takeException(), isNull);
  });
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  AuthRepository repository, {
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  final router = GoRouter(
    initialLocation: const DeleteAccountRoute().location,
    routes: [$deleteAccountRoute],
  );
  addTearDown(router.dispose);
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(repository),
      authProvider.overrideWith(_SignedIn.new),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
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
  return container;
}

/// Drags the page until [finder] is fully inside the window, then lets the
/// list settle. hitTestable() alone accepts widgets just below the window.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  bool onScreen() {
    if (finder.evaluate().isEmpty) return false;
    final rect = tester.getRect(finder.first);
    final window = tester.view.physicalSize / tester.view.devicePixelRatio;
    return rect.top >= 0 && rect.bottom <= window.height;
  }

  for (int attempt = 0; attempt < 30 && !onScreen(); attempt++) {
    await tester.drag(find.byType(SingleChildScrollView).last, const Offset(0, -120));
    await tester.pumpUntilSettled();
  }
  expect(onScreen(), isTrue, reason: 'could not scroll $finder on screen');
}

Future<void> _confirm(WidgetTester tester) async {
  final checkbox = find.byKey(AppWidgetKeys.deleteAccountConfirmCheckbox);
  await _reveal(tester, checkbox);
  await tester.tap(checkbox);
  await tester.pumpUntilSettled();
}

Future<void> _tapSubmit(WidgetTester tester) async {
  final submit = find.byKey(AppWidgetKeys.deleteAccountSubmitButton);
  await _reveal(tester, submit);
  await tester.tap(submit);
  await tester.pumpUntilSettled();
}

String _jwt() {
  String segment(Map<String, Object> claims) =>
      base64Url.encode(utf8.encode(jsonEncode(claims))).replaceAll('=', '');
  final exp = DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
  return '${segment({'alg': 'HS256'})}.${segment({'exp': exp})}.sig';
}

DioException _error(int status, String code) {
  final options = RequestOptions(path: '/users/me');
  return .badResponse(
    statusCode: status,
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: status,
      data: {
        'error': code == 'validation_error' ? {'password': 'incorrect'} : code,
        'code': code,
      },
    ),
  );
}

class _SignedIn extends Auth {
  @override
  AuthState build() => const Authenticated(
    UserModel(
      id: 'u1',
      name: 'Ada',
      lastname: 'Lovelace',
      age: 30,
      gender: 'Other',
      email: 'ada@example.com',
      role: ['customer'],
    ),
  );
}

class _DeletionRepository implements AuthRepository {
  final List<String> passwords = [];
  DioException? failure;

  @override
  Future<void> deleteAccount(String password) async {
    if (failure case final error?) throw error;
    passwords.add(password);
  }

  @override
  Future<({String token, String refreshToken, UserModel user})> login(
    String e,
    String p, {
    String? twoFactorCode,
  }) => throw UnimplementedError();

  @override
  Future<UserModel> register(Map<String, dynamic> body) => throw UnimplementedError();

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
  Future<void> logout(String refreshToken) => throw UnimplementedError();

  @override
  Future<void> requestEmailChange(String newEmail, String password) => throw UnimplementedError();

  @override
  Future<UserModel> confirmEmailChange(String code) => throw UnimplementedError();
}
