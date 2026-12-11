import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _arb(String language) =>
    (jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync()) as Map)
        .cast<String, Object?>();

final _pairedCopy = RegExp(r'\btr\(\s*ref\b|AppLanguage\.text\(');

void main() {
  test('English and Thai translate the same messages', () {
    final english = _arb('en').keys.where((key) => !key.startsWith('@')).toSet();
    final thai = _arb('th').keys.where((key) => !key.startsWith('@')).toSet();
    expect(english.difference(thai), isEmpty, reason: 'missing Thai translations');
    expect(thai.difference(english), isEmpty, reason: 'Thai messages without an English source');
  });

  test('no message carries a leftover Dart escape', () {
    for (final language in ['en', 'th']) {
      for (final entry in _arb(language).entries) {
        final value = entry.value;
        if (value is String) {
          expect(value, isNot(contains(r'\u')), reason: '$language ${entry.key}');
          expect(value, isNot(contains(r"\'")), reason: '$language ${entry.key}');
        }
      }
    }
  });

  test('screens no longer embed paired English/Thai copy', () {
    final offenders = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart') && !file.path.endsWith('.g.dart'))
        .where((file) => _pairedCopy.hasMatch(file.readAsStringSync()))
        .map((file) => file.path)
        .toList();
    expect(offenders, isEmpty, reason: 'use AppLocalizations (lib/l10n/*.arb) instead');
  });
}
