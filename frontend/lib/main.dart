import 'dart:async';

import 'package:ecommerce_frontend/core/config/env_config.dart';
import 'package:ecommerce_frontend/core/push/push_gateway.dart';
import 'package:ecommerce_frontend/core/router/app_router.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/core/theme/app_fonts.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/core/widget/environment_banner.dart';
import 'package:ecommerce_frontend/core/widget/offline_banner.dart';
import 'package:ecommerce_frontend/features/push/presentation/widgets/push_bootstrap.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  // Before anything else can fail: Crash.init sends uncaught framework and
  // async errors to Crashlytics (it replaces the old guarded zone).
  await Crash.init();
  await PushSetup.init();
  AppFonts.registerLicenses();
  // Orientation is declared per device in Info.plist / AndroidManifest, not
  // locked here: a runtime portrait lock fights iPad multitasking.
  runApp(const ProviderScope(child: ShopApp()));
  // Nothing on screen waits for analytics.
  await AnalyticsLog.init();
}

class ShopApp extends ConsumerWidget {
  const ShopApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final settings = ref.watch(appSettingsProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: Locale(settings.languageCode),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) => EnvironmentBanner(
        label: EnvConfig.bannerLabel,
        child: OfflineBanner(child: PushBootstrap(child: child ?? const SizedBox())),
      ),
    );
  }
}
