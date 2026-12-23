import 'dart:convert';
import 'dart:typed_data';

import 'package:ecommerce_frontend/core/files/text_file_picker.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/product_update.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/product_update_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/product_update_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/product_update_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  testWidgets('downloads the products, shows every change, then saves once', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final updates = _Updates();
    final share = _Share();
    await _pump(tester, updates, share);

    await tester.tap(find.text('Download my products'));
    await tester.pumpUntilSettled();
    expect(utf8.decode(share.bytes!), 'the products');

    await tester.tap(find.text('Choose the edited file'));
    await tester.pumpUntilSettled();
    expect(updates.sent, [('edited', true)]);
    expect(find.text('2 changes, not saved yet'), findsOneWidget);
    expect(find.textContaining('80.00'), findsOneWidget);
    expect(find.text('Stock 3 → 10'), findsOneWidget);
    expect(find.text('Shirt (M)'), findsOneWidget);
    expect(
      find.text('The stock is 2 now: something was sold or restocked since the download'),
      findsOneWidget,
    );

    await tester.tap(find.text('Save 2 changes'));
    await tester.pumpUntilSettled();
    expect(updates.sent.last, ('edited', false));
    expect(find.text('2 changes saved'), findsOneWidget);
    expect(find.textContaining('Save 2'), findsNothing);
  });

  testWidgets('fits in Thai at 200% text on a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, _Updates(), _Share(), language: 'th', textScale: 2);
    await tester.ensureVisible(find.text('เลือกไฟล์ที่แก้แล้ว'));
    await tester.tap(find.text('เลือกไฟล์ที่แก้แล้ว'));
    await tester.pumpUntilSettled();
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(
  WidgetTester tester,
  _Updates updates,
  _Share share, {
  String language = 'en',
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub(language)),
        productUpdateRepositoryProvider.overrideWithValue(updates),
        textFilePickerProvider.overrideWithValue(const _Picker()),
        fileShareGatewayProvider.overrideWithValue(share),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
        home: const ProductUpdateScreen(),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

class _Updates implements ProductUpdateRepository {
  final List<(String, bool)> sent = [];

  @override
  Future<Uint8List> download() async => utf8.encode('the products');

  @override
  Future<ProductUpdateResult> send(String csv, {required bool checkOnly}) async {
    sent.add((csv, checkOnly));
    return .fromJson({
      'dry_run': checkOnly,
      'updated': checkOnly ? 0 : 2,
      'changes': [
        {
          'name': 'Mug',
          'old_price_satang': 10000,
          'new_price_satang': 8000,
          'old_stock': 4,
          'new_stock': 4,
        },
        {
          'name': 'Shirt',
          'variant_name': 'M',
          'old_price_satang': 20000,
          'new_price_satang': 20000,
          'old_stock': 3,
          'new_stock': 10,
        },
      ],
      'errors': [
        {'row': 3, 'column': 'stock', 'code': 'stock_changed', 'value': '2'},
      ],
    });
  }
}

class _Picker implements TextFilePicker {
  const _Picker();

  @override
  Future<String?> pickCsv() async => 'edited';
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
