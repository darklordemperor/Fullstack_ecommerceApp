import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'text_file_picker.g.dart';

/// Lets the user choose a spreadsheet saved as text.
abstract interface class TextFilePicker {
  /// The text of the chosen CSV file, or null when none was chosen.
  Future<String?> pickCsv();
}

class NativeTextFilePicker implements TextFilePicker {
  const NativeTextFilePicker();

  // Android has no single type for CSV files: it depends on the app that
  // saved them.
  static const _csv = XTypeGroup(
    label: 'CSV',
    extensions: ['csv', 'tsv', 'txt'],
    mimeTypes: [
      'text/csv',
      'text/comma-separated-values',
      'text/tab-separated-values',
      'text/plain',
      'application/csv',
      'application/vnd.ms-excel',
    ],
    uniformTypeIdentifiers: ['public.comma-separated-values-text', 'public.plain-text'],
    webWildCards: ['text/*'],
  );

  @override
  Future<String?> pickCsv() async {
    final file = await openFile(acceptedTypeGroups: const [_csv]);
    return file == null ? null : decodeSpreadsheetText(await file.readAsBytes());
  }
}

@riverpod
TextFilePicker textFilePicker(Ref ref) => const NativeTextFilePicker();

/// Reads [bytes] as UTF-8 or, when they are not, as Windows-874: Excel on a
/// Thai computer saves plain "CSV" files that way.
String decodeSpreadsheetText(Uint8List bytes) {
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return .fromCharCodes([for (final byte in bytes) _windows874(byte)]);
  }
}

int _windows874(int byte) => switch (byte) {
  < 0x80 => byte,
  0x80 => 0x20AC, // €
  0x85 => 0x2026, // …
  0x91 || 0x92 => 0x2018 + byte - 0x91, // ‘ ’
  0x93 || 0x94 => 0x201C + byte - 0x93, // “ ”
  0x95 => 0x2022, // •
  0x96 || 0x97 => 0x2013 + byte - 0x96, // – —
  0xA0 => 0xA0,
  >= 0xA1 && <= 0xDA || >= 0xDF && <= 0xFB => 0x0E01 + byte - 0xA1,
  _ => 0xFFFD,
};
