import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The app's bundled typefaces (declared in `pubspec.yaml`).
///
/// Text is drawn per character: Inter for Latin letters, digits and
/// symbols, and Noto Sans Thai as the fallback for Thai, whatever the app
/// language. A Thai screen showing an English product name, or an English
/// screen showing a Thai shop name, gets the right face for each part.
abstract final class AppFonts {
  /// Primary family: Latin text.
  static const latin = 'Inter';

  /// Fallback family: Thai text, which Inter has no glyphs for.
  static const thai = 'NotoSansThai';

  /// [ThemeData.fontFamilyFallback]: tried for characters [latin] lacks.
  static const fallback = [thai];

  /// Licence texts shipped with the fonts, keyed by family.
  static const licenseAssets = {
    latin: 'assets/fonts/Inter-OFL.txt',
    thai: 'assets/fonts/NotoSansThai-OFL.txt',
  };

  /// Adds the fonts' SIL Open Font Licences to the app's licence page, as
  /// the licence requires when the fonts are distributed.
  static void registerLicenses() {
    LicenseRegistry.addLicense(_licenses);
  }

  static Stream<LicenseEntry> _licenses() async* {
    for (final MapEntry(key: family, value: asset) in licenseAssets.entries) {
      yield LicenseEntryWithLineBreaks([family], await rootBundle.loadString(asset));
    }
  }
}
