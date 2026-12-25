import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/hide_product_button.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  test('older servers send no hidden flag', () {
    expect(ProductModel.fromJson(const {'id': 'p1'}).hidden, isFalse);
    expect(ProductModel.fromJson(const {'id': 'p1', 'hidden': true}).hidden, isTrue);
  });
}

class _FakeMutation extends SellerProductMutation {
  _FakeMutation(this.calls);

  final List<(String, bool)> calls;

  @override
  SellerProductMutationState build() => const SellerProductMutationState();

  @override
  Future<bool> setHidden(String productId, {required bool hidden}) async {
    calls.add((productId, hidden));
    return true;
  }
}
