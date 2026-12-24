import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/order_file_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/order_file_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/order_file_buttons.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'helpers/settle.dart';

class _FakeFiles implements OrderFileRepository {
  final ranges = <(String, String)>[];
  final slips = <(String, String)>[];
  String? refusal;

  Uint8List _answer() {
    if (refusal case final code?) {
      final request = RequestOptions();
      throw DioException(
        requestOptions: request,
        response: Response(requestOptions: request, statusCode: 400, data: {'code': code}),
      );
    }
    return .fromList([1, 2, 3]);
  }

  @override
  Future<Uint8List> orders({required String from, required String to}) async {
    ranges.add((from, to));
    return _answer();
  }

  @override
  Future<Uint8List> packingSlip(String orderId, {required String language}) async {
    slips.add((orderId, language));
    return _answer();
  }
}

class _FakeShare implements FileShareGateway {
  final files = <(String, String)>[];

  @override
  Future<ShareResult> shareFile({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
    required Rect origin,
    String? subject,
  }) async {
    files.add((fileName, mimeType));
    return const .new('', .success);
  }
}

void main() {
  late _FakeFiles files;
  late _FakeShare share;

  setUp(() {
    files = _FakeFiles();
    share = _FakeShare();
  });

  Future<void> pump(WidgetTester tester, Widget child, {String language = 'en'}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderFileRepositoryProvider.overrideWithValue(files),
          fileShareGatewayProvider.overrideWithValue(share),
        ],
        child: MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pumpUntilSettled();
  }

  testWidgets('downloads the last 30 days unless the seller picks others', (tester) async {
    await pump(tester, const DownloadOrdersButton());
    await tester.tap(find.byKey(AppWidgetKeys.downloadOrders));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Download'));
    await tester.pumpUntilSettled();

    final day = DateFormat('yyyy-MM-dd');
    final now = DateTime.now();
    final (from, to) = (day.format(DateTime(now.year, now.month, now.day - 29)), day.format(now));
    expect(files.ranges, [(from, to)]);
    expect(share.files, [('orders-$from-to-$to.csv', 'text/csv')]);
  });

  testWidgets('says when the days hold too many orders', (tester) async {
    files.refusal = 'order_export_too_large';
    await pump(tester, const DownloadOrdersButton());
    await tester.tap(find.byKey(AppWidgetKeys.downloadOrders));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Download'));
    await tester.pumpUntilSettled();
    expect(share.files, isEmpty);
    expect(find.textContaining('Choose fewer days'), findsOneWidget);
  });

  testWidgets('shares a packing slip in the app language, for paid orders only', (tester) async {
    await pump(
      tester,
      const Column(
        children: [
          PackingSlipButton(orderId: 'o1', status: 'paid'),
          PackingSlipButton(orderId: 'o2', status: 'pending_payment'),
          PackingSlipButton(orderId: 'o3', status: 'refunded'),
        ],
      ),
      language: 'th',
    );
    expect(find.text('ใบจัดสินค้า'), findsOneWidget);
    await tester.tap(find.byKey(AppWidgetKeys.packingSlip('o1')));
    await tester.pumpUntilSettled();
    expect(files.slips, [('o1', 'th')]);
    expect(share.files, [('packing-slip-o1.pdf', 'application/pdf')]);
  });
}
