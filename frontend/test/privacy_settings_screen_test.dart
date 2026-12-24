import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/privacy/domain/repositories/privacy_repository.dart';
import 'package:ecommerce_frontend/features/privacy/presentation/providers/privacy_provider.dart';
import 'package:ecommerce_frontend/features/privacy/presentation/screens/privacy_policy_screen.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'helpers/scroll_helpers.dart';
import 'helpers/settle.dart';

void main() {
  testWidgets('a legacy account accepts the current policy and the user is reloaded', (
    tester,
  ) async {
    final repository = _PrivacyRepositoryFake(policyAccepted: false);
    final refreshes = <DateTime>[];
    await _pump(tester, repository, refreshes: refreshes);

    expect(find.text('Please review and accept the current privacy policy.'), findsOneWidget);
    await tapInList(tester, find.byKey(AppWidgetKeys.privacyAcceptPolicyButton));

    expect(repository.updates, [(accept: privacyPolicyVersion, marketing: null)]);
    expect(
      find.text('You accepted the privacy policy (version $privacyPolicyVersion).'),
      findsOneWidget,
    );
    expect(find.byKey(AppWidgetKeys.privacyAcceptPolicyButton), findsNothing);
    expect(refreshes, hasLength(1), reason: 'the profile must stop asking');
  });

  testWidgets('marketing consent can be granted and withdrawn', (tester) async {
    final repository = _PrivacyRepositoryFake();
    await _pump(tester, repository);

    final toggle = find.byKey(AppWidgetKeys.privacyMarketingSwitch);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await tapInList(tester, toggle);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    expect(find.text('Your choice was saved.'), findsOneWidget);
    await tapInList(tester, toggle);

    expect(repository.updates, [(accept: null, marketing: true), (accept: null, marketing: false)]);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
  });

  testWidgets('a failed consent change keeps the stored value and says why', (tester) async {
    final repository = _PrivacyRepositoryFake()..updateError = _serverError();
    await _pump(tester, repository);

    final toggle = find.byKey(AppWidgetKeys.privacyMarketingSwitch);
    await tapInList(tester, toggle);

    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Your choice was saved.'), findsNothing);
  });

  testWidgets('download my data shares the export as a JSON file', (tester) async {
    final repository = _PrivacyRepositoryFake();
    final share = _FileShareFake();
    await _pump(tester, repository, share: share);

    await tapInList(tester, find.byKey(AppWidgetKeys.privacyExportButton));

    expect(share.files, hasLength(1));
    final file = share.files.single;
    expect(file.name, matches(RegExp(r'^personal-data-\d{4}-\d{2}-\d{2}\.json$')));
    expect(file.mimeType, 'application/json');
    expect(utf8.decode(file.bytes), repository.exportJson);
  });

  testWidgets('a failed export is reported and can be retried', (tester) async {
    final repository = _PrivacyRepositoryFake()..exportError = _serverError();
    final share = _FileShareFake();
    await _pump(tester, repository, share: share);

    await tapInList(tester, find.byKey(AppWidgetKeys.privacyExportButton));
    expect(find.text('Could not prepare your data. Please try again.'), findsOneWidget);
    expect(share.files, isEmpty);

    repository.exportError = null;
    await tapInList(tester, find.byKey(AppWidgetKeys.privacyExportButton));
    expect(share.files, hasLength(1));
  });

  testWidgets('a load failure offers a retry', (tester) async {
    final repository = _PrivacyRepositoryFake()..loadError = _serverError();
    await _pump(tester, repository);

    expect(find.text('Could not load your privacy settings.'), findsOneWidget);
    repository.loadError = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.privacyMarketingSwitch), findsOneWidget);
  });

  testWidgets('an app showing an older policy asks for an update instead of accepting', (
    tester,
  ) async {
    final repository = _PrivacyRepositoryFake(policyAccepted: false, policyVersion: '2099-01-01');
    await _pump(tester, repository);

    expect(
      find.text('The privacy policy was updated. Update the app and try again.'),
      findsOneWidget,
    );
    expect(find.byKey(AppWidgetKeys.privacyAcceptPolicyButton), findsNothing);
  });

  testWidgets('the policy opens from the settings and shows its version', (tester) async {
    await _pump(tester, _PrivacyRepositoryFake());

    await tapInList(tester, find.byKey(AppWidgetKeys.privacyReadPolicyButton));

    expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
    expect(find.text('Version $privacyPolicyVersion'), findsOneWidget);
  });

  for (final screen in ['settings', 'policy']) {
    testWidgets('$screen fits a 320px phone in Thai at 200% text', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        _PrivacyRepositoryFake(policyAccepted: false),
        locale: const Locale('th'),
        textScale: 2,
        initialLocation: screen == 'policy'
            ? const PrivacyPolicyRoute().location
            : const PrivacySettingsRoute().location,
      );
      final bottom = screen == 'policy'
          ? find.text('สิทธิ์ของคุณ')
          : find.byKey(AppWidgetKeys.privacyExportButton);
      // The policy is long: small steps would run out before its end.
      await revealInList(tester, bottom, step: 240);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the profile asks a legacy account to review the policy', (tester) async {
    await _pumpProfile(tester, acceptedVersion: null);
    expect(find.byKey(AppWidgetKeys.profilePrivacyBanner), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.profilePrivacyBanner));
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.privacyMarketingSwitch), findsOneWidget);
  });

  testWidgets('the profile stops asking once the current policy is accepted', (tester) async {
    await _pumpProfile(tester, acceptedVersion: privacyPolicyVersion);
    expect(find.byKey(AppWidgetKeys.profilePrivacyBanner), findsNothing);

    await tapInList(tester, find.byKey(AppWidgetKeys.profilePrivacyButton));
    expect(find.byKey(AppWidgetKeys.privacyMarketingSwitch), findsOneWidget);
  });

  test('the accepted policy version is read from the user consents', () {
    UserModel parse(Object? consents) => .fromJson({'id': 'u1', 'consents': consents});

    expect(parse(null).acceptedPrivacyPolicyVersion, isNull);
    expect(
      parse([
        {'purpose': 'marketing', 'version': 'v1', 'granted': true},
        {'purpose': 'privacy_policy', 'version': 'v2', 'granted': true},
      ]).acceptedPrivacyPolicyVersion,
      'v2',
    );
    expect(
      parse([
        {'purpose': 'privacy_policy', 'version': 'v2', 'granted': false},
      ]).acceptedPrivacyPolicyVersion,
      isNull,
    );
  });

  test('export file names carry the local date', () {
    expect(personalDataFileName(DateTime(2026, 3, 7)), 'personal-data-2026-03-07.json');
  });
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  _PrivacyRepositoryFake repository, {
  _FileShareFake? share,
  List<DateTime>? refreshes,
  Locale locale = const Locale('en'),
  double textScale = 1,
  String? initialLocation,
}) async {
  final router = GoRouter(
    initialLocation: initialLocation ?? const PrivacySettingsRoute().location,
    routes: [$privacySettingsRoute, $privacyPolicyRoute],
  );
  addTearDown(router.dispose);
  final container = ProviderContainer(
    overrides: [
      privacyRepositoryProvider.overrideWithValue(repository),
      fileShareGatewayProvider.overrideWithValue(share ?? _FileShareFake()),
      authProvider.overrideWith(() => _SignedIn(refreshes ?? [])),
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

Future<void> _pumpProfile(WidgetTester tester, {required String? acceptedVersion}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(() => _SignedIn(<DateTime>[], acceptedVersion: acceptedVersion)),
        privacyRepositoryProvider.overrideWithValue(_PrivacyRepositoryFake()),
      ],
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: GoRouter(
          routes: [
            // The profile route is untyped, so mount the screen at the root.
            GoRoute(path: '/', builder: (_, _) => const ProfileScreen()),
            $privacySettingsRoute,
          ],
        ),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

DioException _serverError() {
  final options = RequestOptions(path: '/users/me/consents');
  return .badResponse(
    statusCode: 500,
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: 500,
      data: {'error': 'internal error', 'code': 'internal_error'},
    ),
  );
}

class _SignedIn extends Auth {
  _SignedIn(this._refreshes, {this._acceptedVersion});

  final List<DateTime> _refreshes;
  final String? _acceptedVersion;

  @override
  AuthState build() => Authenticated(
    UserModel(
      id: 'u1',
      name: 'Ada',
      lastname: 'Lovelace',
      age: 30,
      gender: 'Other',
      email: 'ada@example.com',
      role: ['customer'],
      acceptedPrivacyPolicyVersion: _acceptedVersion,
    ),
  );

  @override
  Future<void> refreshMe() async => _refreshes.add(.now());
}

class _PrivacyRepositoryFake implements PrivacyRepository {
  _PrivacyRepositoryFake({bool policyAccepted = true, String policyVersion = privacyPolicyVersion})
    : _state = ConsentState(
        policyVersion: policyVersion,
        policyAccepted: policyAccepted,
        marketing: false,
      );

  ConsentState _state;
  final List<({String? accept, bool? marketing})> updates = [];
  final String exportJson = '{\n  "format_version": 1\n}';
  DioException? loadError;
  DioException? updateError;
  DioException? exportError;

  @override
  Future<ConsentState> consents() async {
    if (loadError case final error?) throw error;
    return _state;
  }

  @override
  Future<ConsentState> updateConsents({String? acceptPolicyVersion, bool? marketing}) async {
    if (updateError case final error?) throw error;
    updates.add((accept: acceptPolicyVersion, marketing: marketing));
    return _state = ConsentState(
      policyVersion: _state.policyVersion,
      policyAccepted: _state.policyAccepted || acceptPolicyVersion != null,
      marketing: marketing ?? _state.marketing,
    );
  }

  @override
  Future<String> exportData() async {
    if (exportError case final error?) throw error;
    return exportJson;
  }
}

class _FileShareFake implements FileShareGateway {
  final List<({String name, String mimeType, Uint8List bytes})> files = [];

  @override
  Future<ShareResult> shareFile({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
    required Rect origin,
    String? subject,
  }) async {
    files.add((name: fileName, mimeType: mimeType, bytes: bytes));
    return const ShareResult('', .success);
  }
}
