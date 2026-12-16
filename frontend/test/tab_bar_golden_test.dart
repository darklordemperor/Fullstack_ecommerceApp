import 'dart:typed_data';

import 'package:ecommerce_frontend/core/router/main_navigation_shell.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

/// Reference images of the floating tab bar, so a later change cannot alter
/// its look unnoticed. Regenerate after an intended change with
/// `flutter test --update-goldens test/tab_bar_golden_test.dart` and look at
/// the images in `test/goldens/` before committing them.
///
/// Text and icons draw as blocks in Flutter's test font, the same on every
/// machine: the images pin the layout, colours, gradient, shadow, selected
/// circle and badges, not glyph shapes.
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

  testWidgets('light theme, Cart open, cart and alert badges', (tester) async {
    await pumpBar(tester, theme: AppTheme.light());
    await expectLater(tabBar, matchesGoldenFile('goldens/tab_bar_light.png'));
  });

  testWidgets('dark theme', (tester) async {
    await pumpBar(tester, theme: AppTheme.dark());
    await expectLater(tabBar, matchesGoldenFile('goldens/tab_bar_dark.png'));
  });

  testWidgets('Thai at 200% text on a small phone', (tester) async {
    await pumpBar(
      tester,
      theme: AppTheme.light(),
      language: 'th',
      size: const Size(320, 640),
      textScale: 2,
    );
    await expectLater(tabBar, matchesGoldenFile('goldens/tab_bar_th_200.png'));
  });
}

/// Accepts up to [tolerance] of differing pixels: font rasterising differs
/// slightly between the Windows machines that create the images and the
/// Linux CI runner, while a real change to the bar moves far more.
class _TolerantComparator extends LocalFileComparator {
  _TolerantComparator(super.testFile);

  static const tolerance = 0.005;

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
