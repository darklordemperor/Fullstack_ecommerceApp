import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_image_gallery.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_product_form_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/variant_photo_picker.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

const _red = 'assets/red.jpg';
const _blue = 'assets/blue.jpg';

void main() {
  test('a variant shows its own photo, another one the first of the product', () {
    final product = ProductModel.fromJson(const {
      'id': 'mug',
      'images': [_red, _blue],
      'variants': [
        {'id': 'red', 'name': 'Red'},
        {'id': 'blue', 'name': 'Blue', 'image': _blue},
      ],
    });
    final [red, blue] = product.variants;
    expect(product.imageOf(red), _red);
    expect(product.imageOf(blue), _blue);
    expect(product.imageOf(null), _red);

    // The form sends an empty photo, so that taking one off is saved.
    expect(SellerVariantDraft.fromModel(blue).photo, _blue);
    expect(red.toJson()['image'], '');
  });

  testWidgets('the gallery turns to the photo of the chosen variant', (tester) async {
    Widget gallery(String? shown) => _App(
      ProductImageGallery(
        images: const [_red, _blue],
        semanticLabel: 'Mug',
        heroTag: 'mug',
        shownImage: shown,
      ),
    );
    await tester.pumpWidget(gallery(null));
    expect(find.text('1/2'), findsOneWidget);
    await tester.pumpWidget(gallery(_blue));
    await tester.pumpUntilSettled();
    expect(find.text('2/2'), findsOneWidget);
    // A variant without a photo leaves the page the customer is on.
    await tester.pumpWidget(gallery(null));
    await tester.pumpUntilSettled();
    expect(find.text('2/2'), findsOneWidget);
  });

  testWidgets('a seller chooses a photo and takes it off again', (tester) async {
    final semantics = tester.ensureSemantics();
    String? chosen;
    await tester.pumpWidget(
      _App(
        StatefulBuilder(
          builder: (context, setState) => VariantPhotoPicker(
            photos: const [_red, _blue],
            selected: chosen,
            onChanged: (photo) => setState(() => chosen = photo),
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Photo 2'));
    await tester.pump();
    expect(chosen, _blue);
    await tester.tap(find.bySemanticsLabel('Photo 2'));
    await tester.pump();
    expect(chosen, isNull);

    await tester.pumpWidget(
      _App(VariantPhotoPicker(photos: const [], selected: null, onChanged: (_) {})),
    );
    expect(find.textContaining('Add product photos below'), findsOneWidget);
    semantics.dispose();
  });
}

class _App extends StatelessWidget {
  const _App(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => ProviderScope(
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}
