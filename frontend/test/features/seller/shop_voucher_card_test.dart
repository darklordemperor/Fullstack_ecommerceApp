import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_storefront_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('a long voucher code is shown whole at text scale $scale', (tester) async {
      const code = 'SUMMERCOFFEEFESTIVAL2026';
      tester.view
        ..physicalSize = const Size(412, 915)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: .linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: SellerVoucherSection(
              vouchers: [
                ShopVoucherCard(
                  discount: '20% off',
                  description: 'All cups',
                  code: code,
                  action: IconButton(
                    tooltip: 'Save',
                    onPressed: () {},
                    icon: const Icon(Icons.bookmark_add_outlined),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final text = find.byType(SelectableText);
      final line = tester.renderObject<RenderEditable>(
        find.descendant(
          of: text,
          matching: find.byWidgetPredicate(
            (widget) => widget.runtimeType.toString() == '_Editable',
          ),
        ),
      );
      final boxes = line.getBoxesForSelection(
        const TextSelection(baseOffset: 0, extentOffset: code.length),
      );
      for (final box in boxes) {
        expect(box.right, lessThanOrEqualTo(line.size.width));
        expect(box.bottom, lessThanOrEqualTo(line.size.height));
      }
      expect(
        tester.getRect(text).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(ShopVoucherCard)).bottom),
      );
    });
  }
}
