import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/copy_product_button.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/hide_product_button.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  for (final hidden in [false, true]) {
    testWidgets('a product that is hidden: $hidden can be switched', (tester) async {
      final calls = <(String, bool)>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sellerProductMutationProvider.overrideWith(() => _FakeMutation(calls))],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: HideProductButton(productId: 'p1', productName: 'Mug', hidden: hidden),
            ),
          ),
        ),
      );
      expect(find.text(hidden ? 'Show in shop' : 'Hide from shop'), findsOneWidget);
      await tester.tap(find.byKey(AppWidgetKeys.hideProductButton('p1')));
      await tester.pump();
      expect(calls, [('p1', !hidden)]);
      expect(find.byType(SnackBar), findsOneWidget);
    });
  }

  testWidgets('a hidden product can be planned for a time', (tester) async {
    final planned = <DateTime>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sellerProductMutationProvider.overrideWith(() => _FakeMutation([], planned: planned)),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: HideProductButton(productId: 'p1', productName: 'Mug', hidden: true),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(AppWidgetKeys.scheduleProductButton('p1')));
    await tester.pumpUntilSettled();
    // The first of next month is always ahead and within the ninety days.
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('1'));
    await tester.tap(find.text('OK'));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('OK'));
    await tester.pumpUntilSettled();
    expect(planned.single.isAfter(.now()), isTrue);
    expect(planned.single.day, 1);
    expect(find.textContaining('Mug goes on sale'), findsOneWidget);
  });

  testWidgets('a copy that fails says so', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sellerProductMutationProvider.overrideWith(() => _FakeMutation([]))],
        child: const MaterialApp(
          locale: Locale('th'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CopyProductButton(productId: 'p1', productName: 'Mug'),
          ),
        ),
      ),
    );
    expect(find.text('คัดลอกสินค้า'), findsOneWidget);
    await tester.tap(find.byKey(AppWidgetKeys.copyProductButton('p1')));
    await tester.pump();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('คัดลอกแล้ว'), findsNothing);
  });

  test('a planned product carries its time', () {
    final product = ProductModel.fromJson(const {
      'id': 'p1',
      'hidden': true,
      'publish_at': '2027-01-01T03:00:00Z',
    });
    expect(product.publishAt?.toUtc(), DateTime.utc(2027, 1, 1, 3));
  });

  test('older servers send no hidden flag', () {
    expect(ProductModel.fromJson(const {'id': 'p1'}).hidden, isFalse);
    expect(ProductModel.fromJson(const {'id': 'p1', 'hidden': true}).hidden, isTrue);
  });
}

class _FakeMutation extends SellerProductMutation {
  _FakeMutation(this.calls, {this.planned = const []});

  final List<(String, bool)> calls;
  final List<DateTime> planned;

  @override
  Future<bool> schedule(String productId, DateTime publishAt) async {
    planned.add(publishAt);
    return true;
  }

  @override
  SellerProductMutationState build() => const SellerProductMutationState();

  @override
  Future<String?> copy(String productId, {required String name}) async {
    expect(name, 'Mug (สำเนา)');
    state = SellerProductMutationState(errorSerial: 1, error: StateError('offline'));
    return null;
  }

  @override
  Future<bool> setHidden(String productId, {required bool hidden}) async {
    calls.add((productId, hidden));
    return true;
  }
}
