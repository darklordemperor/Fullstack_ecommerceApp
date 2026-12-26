import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:ecommerce_frontend/core/router/main_navigation_shell.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/home/presentation/providers/tab_badges_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

/// Reference images of the floating tab bar, so a later change cannot alter
/// its look unnoticed.
///
/// Text and icons draw as blocks in Flutter's test font: the images pin the
/// layout, colours, gradient, shadow, selected circle and badges, not glyph
/// shapes. The blocks still land on different sub-pixel positions on Windows
/// and Linux, so their edges anti-alias differently (about 1% of the pixels).
/// The images are therefore made on Linux, where CI runs, and compared only
/// there. Regenerate them after an intended change with
/// `scripts/update-goldens.ps1` (Flutter on Linux in Docker), and look at the
/// images in `test/goldens/` before committing them.
void main() {
  setUpAll(() {
    final local = goldenFileComparator as LocalFileComparator;
    goldenFileComparator = _TolerantComparator(local.basedir.resolve('tab_bar_golden_test.dart'));
  });

  Future<void> pumpBar(
    WidgetTester tester, {
    required ThemeData theme,
    String language = 'en',
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(() => SettingsStub(language)),
          cartProvider.overrideWith(CartStub.new),
          tabBadgesProvider.overrideWith(TabBadgesStub.new),
          authProvider.overrideWith(SignedInAuthStub.new),
          chatRepositoryProvider.overrideWithValue(FakeChatRepository()),
          notificationsProvider.overrideWith(
            (ref) async => const NotificationPageModel(items: [], meta: .empty, unreadCount: 3),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MainNavigationShell(
            currentIndex: 2,
            onSelected: (_) {},
            child: ColoredBox(color: theme.colorScheme.surface),
          ),
        ),
      ),
    );
    await tester.pumpUntilSettled();
  }

  final tabBar = find.byType(MainFloatingNavigationBar);
  // Skipped elsewhere: see above.
  final notLinux = !Platform.isLinux;

  testWidgets('light theme, Cart open, cart and alert badges', (tester) async {
    await pumpBar(tester, theme: AppTheme.light());
    await expectLater(tabBar, matchesGoldenFile('goldens/tab_bar_light.png'));
  }, skip: notLinux);

  testWidgets('dark theme', (tester) async {
    await pumpBar(tester, theme: AppTheme.dark());
    await expectLater(tabBar, matchesGoldenFile('goldens/tab_bar_dark.png'));
  }, skip: notLinux);

  testWidgets('Thai at 200% text on a small phone', (tester) async {
    await pumpBar(
      tester,
      theme: AppTheme.light(),
      language: 'th',
      size: const Size(320, 640),
      textScale: 2,
    );
    await expectLater(tabBar, matchesGoldenFile('goldens/tab_bar_th_200.png'));
  }, skip: notLinux);
}

/// Accepts up to [tolerance] of differing pixels (about 38 in the 390 px bar)
/// as a margin for rendering noise between Linux machines. Linux renders
/// these images identically run after run; a moved badge, label or colour
/// changes far more.
class _TolerantComparator extends LocalFileComparator {
  _TolerantComparator(super.testFile);

  static const tolerance = 0.001;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= tolerance) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
