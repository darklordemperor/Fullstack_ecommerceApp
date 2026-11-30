import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final outputDirectory = Platform.environment['E2E_ARTIFACT_DIR'];
  if (outputDirectory == null) {
    throw ArgumentError('Set E2E_ARTIFACT_DIR to the host evidence directory.');
  }
  await Directory(outputDirectory).create(recursive: true);
  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      await File('$outputDirectory/$name.png').writeAsBytes(bytes);
      return true;
    },
    writeResponseOnFailure: true,
    responseDataCallback: (data) async {
      await File('$outputDirectory/result.json').writeAsString(jsonEncode(data));
    },
  );
}
