import 'dart:convert';
import 'dart:io';

import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks of the iOS project that need no Mac: the Mac build in
/// `.github/workflows/ios.yml` runs only when iOS files or packages change.
void main() {
  final project = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
  final info = File('ios/Runner/Info.plist').readAsStringSync();

  test('the app supports only iOS versions that every plugin supports', () {
    final targets = RegExp(r'IPHONEOS_DEPLOYMENT_TARGET = ([\d.]+);')
        .allMatches(project)
        .map((match) => double.parse(match[1]!))
        .toSet();
    expect(targets, hasLength(1), reason: 'every build configuration has the same minimum');

    final plugins = jsonDecode(File('.flutter-plugins-dependencies').readAsStringSync()) as Map;
    final tooNew = <String>[];
    var read = 0;
    for (final plugin in (plugins['plugins'] as Map)['ios'] as List) {
      final {'name': String name, 'path': String path} = plugin as Map;
      for (final folder in ['ios', 'darwin']) {
        final manifest = File('$path/$folder/$name/Package.swift');
        final text = manifest.existsSync() ? manifest.readAsStringSync() : '';
        final minimum = RegExp(r'\.iOS\("([\d.]+)"\)').firstMatch(text)?.group(1);
        if (minimum != null) {
          read++;
          if (double.parse(minimum) > targets.single) tooNew.add('$name needs iOS $minimum');
        }
      }
    }
    expect(read, greaterThan(5), reason: 'the plugin manifests were found');
    expect(tooNew, isEmpty);
  });

  test('camera and photo access are explained in every language of the app', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final language = locale.languageCode;
      final texts = File('ios/Runner/$language.lproj/InfoPlist.strings').readAsStringSync();
      for (final key in ['NSCameraUsageDescription', 'NSPhotoLibraryUsageDescription']) {
        expect(info, contains('<key>$key</key>'));
        expect(texts, matches(RegExp('$key = ".{10,}";')), reason: language);
      }
      expect(info, contains('<string>$language</string>'));
      expect(project, contains('path = $language.lproj/InfoPlist.strings;'));
    }
  });
}
