import 'package:ecommerce_frontend/core/widget/environment_banner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('environment ribbon stays clear of the app bar actions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (context, child) => EnvironmentBanner(label: 'DEV', child: child!),
        home: Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                tooltip: 'Cart',
                onPressed: () {},
                icon: const Icon(Icons.shopping_cart_outlined),
              ),
            ],
          ),
        ),
      ),
    );

    final banner = tester.widget<Banner>(find.byType(Banner));
    expect(banner.message, 'DEV');
    // The top corners hold the menu/back button and the last app bar action.
    expect(banner.location, isNot(BannerLocation.topEnd));
    expect(banner.location, isNot(BannerLocation.topStart));
  });

  testWidgets('production builds show no ribbon', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: EnvironmentBanner(label: null, child: Text('home')),
      ),
    );

    expect(find.byType(Banner), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });
}
