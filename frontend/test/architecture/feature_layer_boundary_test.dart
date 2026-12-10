import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final featureRoot = Directory('lib/features');

  test('feature roots use clean architecture layer names', () {
    const legacyDirectories = {'model', 'provider', 'screen', 'widget'};
    final violations = <String>[];

    for (final feature in featureRoot.listSync().whereType<Directory>()) {
      for (final child in feature.listSync().whereType<Directory>()) {
        final name = child.uri.pathSegments.where((segment) => segment.isNotEmpty).last;
        if (legacyDirectories.contains(name)) {
          violations.add(child.path);
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Move legacy feature folders into data, domain, or presentation.',
    );
  });

  test('domain and data dependencies point inward', () {
    final violations = <String>[];

    for (final file
        in featureRoot
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.endsWith('.dart'))) {
      final normalizedPath = file.path.replaceAll('\\', '/');
      final imports = file.readAsLinesSync().where((line) => line.trimLeft().startsWith('import '));

      if (normalizedPath.contains('/domain/')) {
        const forbiddenDomainImports = <String>[
          '/data/',
          '/presentation/',
          'package:dio/',
          'package:flutter/',
          'package:flutter_riverpod/',
          'package:go_router/',
          'package:riverpod_annotation/',
        ];
        for (final import in imports) {
          if (forbiddenDomainImports.any(import.contains)) {
            violations.add('$normalizedPath: $import');
          }
        }
      }

      if (normalizedPath.contains('/data/')) {
        for (final import in imports) {
          if (import.contains('/presentation/')) {
            violations.add('$normalizedPath: $import');
          }
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Domain must stay framework-free and data must not depend on UI.',
    );
  });
}
