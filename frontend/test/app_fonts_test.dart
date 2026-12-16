import 'package:ecommerce_frontend/core/theme/app_fonts.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('both themes draw Latin in Inter and fall back to Noto Sans Thai', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final styles = {
        'displayLarge': theme.textTheme.displayLarge,
        'headlineSmall': theme.textTheme.headlineSmall,
        'titleLarge': theme.textTheme.titleLarge,
        'bodyMedium': theme.textTheme.bodyMedium,
        'labelSmall': theme.textTheme.labelSmall,
        'primary bodyMedium': theme.primaryTextTheme.bodyMedium,
      };
      for (final MapEntry(key: name, value: style) in styles.entries) {
        expect(style?.fontFamily, AppFonts.latin, reason: '${theme.brightness} $name');
        expect(style?.fontFamilyFallback, AppFonts.fallback, reason: '${theme.brightness} $name');
      }
    }
    // The light theme's own heavier titles survive the family change.
    expect(AppTheme.light().textTheme.titleLarge?.fontWeight, FontWeight.w800);
  });

  test('the fonts ship with their SIL Open Font Licences', () async {
    AppFonts.registerLicenses();
    final entries = await LicenseRegistry.licenses.toList();
    for (final family in [AppFonts.latin, AppFonts.thai]) {
      final entry = entries.where((license) => license.packages.contains(family)).firstOrNull;
      expect(entry, isNotNull, reason: '$family licence registered');
      final text = entry!.paragraphs.map((paragraph) => paragraph.text).join('\n');
      expect(text, contains('SIL Open Font License, Version 1.1'));
    }
  });
}
