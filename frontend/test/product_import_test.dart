import 'dart:convert';
import 'dart:typed_data';

import 'package:ecommerce_frontend/core/files/text_file_picker.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/product_import.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/product_import_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/product_import_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/product_import_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  test('reads UTF-8 and what Excel saves on a Thai computer', () {
    expect(decodeSpreadsheetText(utf8.encode('โคมไฟ,฿10')), 'โคมไฟ,฿10');
    // "โคมไฟ" in Windows-874, then a euro sign.
    final thai = Uint8List.fromList([0xE2, 0xA4, 0xC1, 0xE4, 0xBF, 0x2C, 0x80]);
    expect(decodeSpreadsheetText(thai), 'โคมไฟ,€');
  });

  testWidgets('shows what a file would add, then adds it once', (tester) async {
    final imports = _Imports();
    await _pump(tester, imports, picked: 'the file');
    expect(find.byType(FilledButton), findsOneWidget, reason: 'nothing to add yet');

    await tester.tap(find.text('Choose a file'));
    await tester.pumpUntilSettled();
    expect(imports.sent, [('the file', true)]);
    expect(find.text('1 product can be added'), findsOneWidget);
    expect(find.textContaining('1 line needs a fix'), findsOneWidget);
    expect(find.text('Line 3 · free'), findsOneWidget);
    expect(find.text('Lamp'), findsOneWidget);

    await tester.tap(find.text('Add 1 product'));
    await tester.tap(find.text('Add 1 product'), warnIfMissed: false);
    await tester.pumpUntilSettled();
    expect(imports.sent, [('the file', true), ('the file', false)]);
    expect(find.text('1 product added'), findsOneWidget);
    expect(find.text('Add 1 product'), findsNothing);
  });

  testWidgets('closing the file picker changes nothing', (tester) async {
    final imports = _Imports();
    await _pump(tester, imports);
    await tester.tap(find.text('Choose a file'));
    await tester.pumpUntilSettled();
    expect(imports.sent, isEmpty);
  });

  testWidgets('the Thai template opens in Excel and has the Thai titles', (tester) async {
    final share = _Share();
    await _pump(tester, _Imports(), language: 'th', share: share, textScale: 2);
    await tester.ensureVisible(find.text('รับไฟล์ตัวอย่าง'));
    await tester.tap(find.text('รับไฟล์ตัวอย่าง'));
    await tester.pumpUntilSettled();
    expect(share.bytes!.take(3), [0xEF, 0xBB, 0xBF]);
    expect(utf8.decode(share.bytes!), contains('ชื่อสินค้า,รายละเอียด,หมวดหมู่,ราคา,สต็อก\n'));
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(
  WidgetTester tester,
  _Imports imports, {
  String? picked,
  String language = 'en',
  _Share? share,
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub(language)),
        productImportRepositoryProvider.overrideWithValue(imports),
        textFilePickerProvider.overrideWithValue(_Picker(picked)),
        if (share != null) fileShareGatewayProvider.overrideWithValue(share),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
        home: const ProductImportScreen(),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

class _Imports implements ProductImportRepository {
  final List<(String, bool)> sent = [];

  @override
  Future<ProductImportResult> send(String csv, {required bool checkOnly}) async {
    sent.add((csv, checkOnly));
    return .fromJson({
      'dry_run': checkOnly,
      'created': checkOnly ? 0 : 1,
      'products': [
        {'row': 2, 'name': 'Lamp', 'category': 'Electronics', 'price_satang': 129050, 'stock': 3},
      ],
      'errors': [
        {'row': 3, 'column': 'price', 'code': 'invalid_price', 'value': 'free'},
      ],
    });
  }
}

class _Picker implements TextFilePicker {
  const _Picker(this.text);

  final String? text;

  @override
  Future<String?> pickCsv() async => text;
}

class _Share implements FileShareGateway {
  Uint8List? bytes;

  @override
  Future<ShareResult> shareFile({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
    required Rect origin,
    String? subject,
  }) async {
    this.bytes = bytes;
    return const ShareResult('', .success);
  }
}
