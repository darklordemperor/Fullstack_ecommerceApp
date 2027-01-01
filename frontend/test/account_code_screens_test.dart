import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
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
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group('ChangeEmailScreen', () {
    Future<void> open(
      WidgetTester tester,
      _AccountRepository repository, {
      Locale? locale,
      double scale = 1,
    }) => _pump(
      tester,
      repository,
      signedIn: _user(verified: true),
      locale: locale ?? const Locale('en'),
      textScale: scale,
      open: (c) => const ChangeEmailRoute().push<void>(c),
    );

    testWidgets('moves the account once the code from the new address is entered', (tester) async {
      final repository = _AccountRepository();
      await open(tester, repository);
      await _askForEmailChange(tester, email: 'ada@example.com');
      expect(find.text('Your account uses this email already'), findsOneWidget);
      expect(repository.emailChanges, isEmpty);

      await _askForEmailChange(tester);
      expect(repository.emailChanges, [('new@example.com', 'abc12345')]);
      await tester.enterText(find.byKey(AppWidgetKeys.changeEmailCodeField), '123456');
      await _tap(tester, AppWidgetKeys.changeEmailConfirmButton);
      expect(find.text('Sign in stub'), findsOneWidget);
      expect(find.text('You sign in with new@example.com from now on.'), findsOneWidget);
    });

    testWidgets('says on the right field what the server refused', (tester) async {
      final repository = _AccountRepository()
        ..changeFailure = _validationError('/users/me/email/change', {'password': 'incorrect'});
      await open(tester, repository);
      await _askForEmailChange(tester, password: 'wrong');
      expect(find.text('Current password is incorrect'), findsOneWidget);

      repository.changeFailure = _error('/users/me/email/change', 409, 'conflict');
      await _askForEmailChange(tester);
      expect(find.text('Another account uses this email'), findsOneWidget);

      repository.changeFailure = null;
      await _askForEmailChange(tester, email: 'free@example.com');
      repository.changeFailure = _validationError('/users/me/email/change/confirm', {
        'code': 'wrong',
      });
      await tester.enterText(find.byKey(AppWidgetKeys.changeEmailCodeField), '000000');
      await _tap(tester, AppWidgetKeys.changeEmailConfirmButton);
      expect(
        find.text('The code is wrong or has expired. Request a new one if needed.'),
        findsOneWidget,
      );
    });

    testWidgets('fits a small phone with large Thai text', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, _AccountRepository(), locale: const Locale('th'), scale: 2);
      await _scrollTo(tester, find.byKey(AppWidgetKeys.changeEmailSendButton));
      expect(tester.takeException(), isNull);
    });
  });

  group('ForgotPasswordScreen', () {
    testWidgets('validates the email before asking for a code', (tester) async {
      final repository = _AccountRepository();
      await _pump(tester, repository, open: (c) => const ForgotPasswordRoute().push<void>(c));

      await tester.enterText(find.byKey(AppWidgetKeys.forgotEmailField), 'not-an-email');
      await tester.tap(find.byKey(AppWidgetKeys.forgotSendCodeButton));
      await tester.pumpUntilSettled();

      expect(find.text('Enter a valid email'), findsOneWidget);
      expect(repository.resetRequests, isEmpty);
    });

    testWidgets('sends a code, then resets the password and returns to sign in', (tester) async {
      final repository = _AccountRepository();
      await _pump(
        tester,
        repository,
        open: (c) => const ForgotPasswordRoute(email: ' ada@example.com ').push<void>(c),
      );

      await tester.tap(find.byKey(AppWidgetKeys.forgotSendCodeButton));
      await tester.pump();
      await tester.pump();
      expect(repository.resetRequests, ['ada@example.com']);
      expect(
        find.text(
          'If an account uses ada@example.com, a code is on its way. '
          'It expires in 10 minutes.',
        ),
        findsOneWidget,
      );
      expect(find.text('Resend in 60s'), findsOneWidget, reason: 'resend waits for the cooldown');

      await _fillReset(tester, code: '123456', password: 'N3w-Password');
      await _tap(tester, AppWidgetKeys.forgotResetButton);

      expect(repository.resets, [('ada@example.com', '123456', 'N3w-Password')]);
      expect(find.text('Sign in stub'), findsOneWidget);
      expect(find.text('Password reset. Sign in with your new password.'), findsOneWidget);
    });

    testWidgets('shows a wrong code on the code field until it is edited', (tester) async {
      final repository = _AccountRepository()
        ..resetFailure = _validationError('/auth/password/reset', {'code': 'invalid'});
      await _pump(
        tester,
        repository,
        open: (c) => const ForgotPasswordRoute(email: 'ada@example.com').push<void>(c),
      );
      await tester.tap(find.byKey(AppWidgetKeys.forgotSendCodeButton));
      await tester.pumpUntilSettled();

      await _fillReset(tester, code: '000000', password: 'N3w-Password');
      await _tap(tester, AppWidgetKeys.forgotResetButton);

      const message = 'The code is wrong or has expired. Request a new one if needed.';
      await _scrollTo(tester, find.text(message), up: true);
      expect(find.text(message), findsOneWidget);
      expect(find.text('Sign in stub'), findsNothing);
      await tester.enterText(find.byKey(AppWidgetKeys.forgotCodeField), '123456');
      await tester.pump();
      expect(find.text(message), findsNothing);
    });

    testWidgets('fits a 320px phone in Thai at 200% text', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        _AccountRepository(),
        open: (c) => const ForgotPasswordRoute(email: 'ada@example.com').push<void>(c),
        locale: const Locale('th'),
        textScale: 2,
      );
      await tester.tap(find.byKey(AppWidgetKeys.forgotSendCodeButton));
      await tester.pumpUntilSettled();
      await _tap(tester, AppWidgetKeys.forgotResetButton);

      expect(tester.takeException(), isNull);
      // Submitting the empty form shows the localized validation error.
      expect(find.text('กรอกรหัส 6 หลัก'), findsOneWidget);
    });
  });

  group('VerifyEmailScreen', () {
    testWidgets('sends a code on request and verifies the signed-in user', (tester) async {
      final repository = _AccountRepository();
      await _pump(
        tester,
        repository,
        signedIn: _user(verified: false),
        open: (c) => const VerifyEmailRoute().push<void>(c),
      );

      expect(repository.verificationRequests, 0, reason: 'opening the screen sends nothing');
      await tester.tap(find.byKey(AppWidgetKeys.verifyEmailSendButton));
      await tester.pumpUntilSettled();
      expect(repository.verificationRequests, 1);

      await tester.enterText(find.byKey(AppWidgetKeys.verifyEmailCodeField), '123456');
      await tester.tap(find.byKey(AppWidgetKeys.verifyEmailSubmitButton));
      await tester.pumpUntilSettled();

      expect(repository.verifiedCodes, ['123456']);
      expect(find.text('Sign in stub'), findsOneWidget);
      expect(find.text('Email verified'), findsOneWidget);
      final container = ProviderScope.containerOf(tester.element(find.text('Sign in stub')));
      expect(container.read(authProvider).user?.emailVerified, isTrue);
    });

    testWidgets('lets the user enter a recently sent code after a 429', (tester) async {
      final repository = _AccountRepository()
        ..verificationFailure = _error('/users/me/email/verification', 429, 'rate_limited');
      await _pump(
        tester,
        repository,
        signedIn: _user(verified: false),
        open: (c) => const VerifyEmailRoute().push<void>(c),
      );

      await tester.tap(find.byKey(AppWidgetKeys.verifyEmailSendButton));
      await tester.pumpUntilSettled();

      expect(find.byKey(AppWidgetKeys.verifyEmailCodeField), findsOneWidget);
      expect(
        find.text('A code was sent recently. Wait a minute before requesting another.'),
        findsOneWidget,
      );
    });

    testWidgets('shows a wrong code on the field', (tester) async {
      final repository = _AccountRepository()
        ..verifyFailure = _validationError('/users/me/email/verify', {'code': 'invalid'});
      await _pump(
        tester,
        repository,
        signedIn: _user(verified: false),
        open: (c) => const VerifyEmailRoute().push<void>(c),
      );
      await tester.tap(find.byKey(AppWidgetKeys.verifyEmailSendButton));
      await tester.pumpUntilSettled();
      await tester.enterText(find.byKey(AppWidgetKeys.verifyEmailCodeField), '000000');
      await tester.tap(find.byKey(AppWidgetKeys.verifyEmailSubmitButton));
      await tester.pumpUntilSettled();

      expect(
        find.text('The code is wrong or has expired. Request a new one if needed.'),
        findsOneWidget,
      );
      expect(find.text('Sign in stub'), findsNothing);
    });

    testWidgets('shows the verified state without offering a code', (tester) async {
      await _pump(
        tester,
        _AccountRepository(),
        signedIn: _user(verified: true),
        open: (c) => const VerifyEmailRoute().push<void>(c),
      );
      expect(find.text('Email verified'), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.verifyEmailSendButton), findsNothing);
    });
  });
}

UserModel _user({required bool verified, String email = 'ada@example.com'}) => UserModel(
  id: 'u1',
  name: 'Ada',
  lastname: 'Lovelace',
  age: 30,
  gender: 'Other',
  email: email,
  role: const ['customer'],
  emailVerified: verified,
);

Future<void> _askForEmailChange(
  WidgetTester tester, {
  String email = 'new@example.com',
  String password = 'abc12345',
}) async {
  await tester.enterText(find.byKey(AppWidgetKeys.changeEmailNewField), email);
  await tester.enterText(find.byKey(AppWidgetKeys.changeEmailPasswordField), password);
  await tester.pump(); // Editing takes the last refusal away.
  await _tap(tester, AppWidgetKeys.changeEmailSendButton);
}

Future<void> _pump(
  WidgetTester tester,
  AuthRepository repository, {
  required Future<void> Function(BuildContext context) open,
  UserModel? signedIn,
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: Center(
            child: TextButton(onPressed: () => open(context), child: const Text('Sign in stub')),
          ),
        ),
      ),
      $forgotPasswordRoute,
      $verifyEmailRoute,
      $changeEmailRoute,
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        authProvider.overrideWith(() => _AuthStub(signedIn)),
      ],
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
  await tester.tap(find.text('Sign in stub'));
  await tester.pumpUntilSettled();
}

Future<void> _fillReset(
  WidgetTester tester, {
  required String code,
  required String password,
}) async {
  for (final (key, text) in [
    (AppWidgetKeys.forgotCodeField, code),
    (AppWidgetKeys.forgotNewPasswordField, password),
    (AppWidgetKeys.forgotConfirmPasswordField, password),
  ]) {
    await _scrollTo(tester, find.byKey(key));
    await tester.enterText(find.byKey(key), text);
  }
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await _scrollTo(tester, find.byKey(key));
  await tester.tap(find.byKey(key));
  await tester.pumpUntilSettled();
}

/// Drags the page until [finder] is fully inside the window. hitTestable()
/// alone accepts widgets just below the window, so check the rectangle.
Future<void> _scrollTo(WidgetTester tester, Finder finder, {bool up = false}) async {
  bool onScreen() {
    if (finder.evaluate().isEmpty) return false;
    final rect = tester.getRect(finder.first);
    final window = tester.view.physicalSize / tester.view.devicePixelRatio;
    return rect.top >= 0 && rect.bottom <= window.height;
  }

  for (int attempt = 0; attempt < 30 && !onScreen(); attempt++) {
    // Drag the page list, not a text field's internal scrollable.
    await tester.drag(find.byType(SingleChildScrollView).last, Offset(0, up ? 120 : -120));
    await tester.pumpUntilSettled();
  }
  expect(onScreen(), isTrue, reason: 'could not scroll $finder on screen');
}

DioException _error(String path, int status, String code, [Object? fields]) {
  final options = RequestOptions(path: path);
  return .badResponse(
    statusCode: status,
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: status,
      data: {'error': fields ?? code, 'code': code},
    ),
  );
}

DioException _validationError(String path, Map<String, String> fields) =>
    _error(path, 400, 'validation_error', fields);

class _AuthStub extends Auth {
  _AuthStub(this.user);

  final UserModel? user;

  @override
  AuthState build() => user == null ? const Unauthenticated() : Authenticated(user!);
}

class _AccountRepository implements AuthRepository {
  final List<String> resetRequests = [];
  final List<(String, String, String)> resets = [];
  final List<String> verifiedCodes = [];
  int verificationRequests = 0;
  DioException? resetFailure;
  DioException? verificationFailure;
  DioException? verifyFailure;

  @override
  Future<void> requestPasswordReset(String email) async => resetRequests.add(email);

  @override
  Future<void> resetPassword(String email, String code, String newPassword) async {
    if (resetFailure case final failure?) throw failure;
    resets.add((email, code, newPassword));
  }

  @override
  Future<void> requestEmailVerification() async {
    verificationRequests++;
    if (verificationFailure case final failure?) throw failure;
  }

  @override
  Future<UserModel> verifyEmail(String code) async {
    if (verifyFailure case final failure?) throw failure;
    verifiedCodes.add(code);
    return _user(verified: true);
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
  Future<void> deleteAccount(String password) => throw UnimplementedError();

  @override
  Future<void> logout(String refreshToken) => throw UnimplementedError();

  final List<(String, String)> emailChanges = [];
  DioException? changeFailure;

  @override
  Future<void> requestEmailChange(String newEmail, String password) async {
    if (changeFailure case final failure?) throw failure;
    emailChanges.add((newEmail, password));
  }

  @override
  Future<UserModel> confirmEmailChange(String code) async {
    if (changeFailure case final failure?) throw failure;
    final (email, _) = emailChanges.last;
    return _user(verified: true, email: email);
  }
}
