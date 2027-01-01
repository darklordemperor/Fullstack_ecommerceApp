import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_details.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_specifications.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/product_details_fields.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final ProductModel _shirt = .fromJson(const {
  'id': 'shirt',
  'name': 'Shirt',
  'specifications': [
    {'name': 'Material', 'value': 'Linen'},
  ],
  'size_table': {
    'columns': ['Size', 'Chest'],
    'rows': [
      ['S', '90'],
      ['M', ''],
    ],
  },
});

Future<void> _pump(WidgetTester tester, Widget child, {String language = 'en'}) =>
    tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );

void main() {
  test('a size table is read from commas or a spreadsheet', () {
    final table = SizeTableModel.tryParse('Size, Chest\n\nS, 90\n M ,\n');
    expect(table?.toJson(), {
      'columns': ['Size', 'Chest'],
      'rows': [
        ['S', '90'],
        ['M', ''],
      ],
    });
    final pasted = SizeTableModel.tryParse('Size\tChest, cm\r\nS\t90,5\r\n');
    expect(pasted?.rows.single, ['S', '90,5']);
    expect(SizeTableModel.tryParse(pasted!.asText)?.toJson(), pasted.toJson());
    for (final bad in [
      '',
      'Size, Chest',
      'Size\nS',
      'Size, Chest\nS',
      'Size, \nS, 1',
      'A, B\n, 1',
    ]) {
      expect(SizeTableModel.tryParse(bad), isNull, reason: bad);
    }
  });

  testWidgets('a shop adds facts and sees what is wrong', (tester) async {
    final draft = ProductDetailsDraft()..fill(_shirt);
    addTearDown(draft.dispose);
    final form = GlobalKey<FormState>();
    await _pump(
      tester,
      Form(
        key: form,
        child: ProductDetailsFields(draft: draft),
      ),
    );
    expect(find.byType(SizeTableView), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Material'), findsNothing);

    await tester.tap(find.widgetWithText(ActionChip, 'Weight'));
    await tester.pump();
    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Enter a value.'), findsOneWidget);
    await tester.enterText(find.byKey(AppWidgetKeys.specificationValue(1)), '200 g');
    await tester.tap(find.byKey(AppWidgetKeys.specificationAdd));
    await tester.pump();
    // A row nobody filled in is no mistake.
    expect(form.currentState!.validate(), isTrue);
    await tester.enterText(find.byKey(AppWidgetKeys.specificationName(2)), 'material');
    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('This name is already used.'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Remove specification').last);
    await tester.enterText(find.byKey(AppWidgetKeys.sizeTableText), 'Size, Chest\nS');
    await tester.pump();
    expect(form.currentState!.validate(), isFalse);
    await tester.enterText(find.byKey(AppWidgetKeys.sizeTableText), '');
    expect(form.currentState!.validate(), isTrue);
    expect(draft.toJson(), {
      'specifications': [
        {'name': 'Material', 'value': 'Linen'},
        {'name': 'Weight', 'value': '200 g'},
      ],
      'size_table': {'columns': <String>[], 'rows': <List<String>>[]},
    });
  });

  testWidgets('shoppers read them on a phone in Thai at 200% text', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final draft = ProductDetailsDraft()..fill(_shirt);
    addTearDown(draft.dispose);
    await _pump(
      tester,
      Column(
        children: [
          ProductSpecificationsPanel(product: _shirt),
          Form(child: ProductDetailsFields(draft: draft)),
        ],
      ),
      language: 'th',
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Linen'), findsWidgets);
    expect(find.text('–'), findsNWidgets(2));
  });
}
