import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/parcel_carrier_field.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  testWidgets('a followed carrier fills in the name', (tester) async {
    final carrier = await _pump(tester, const ['Demo Express']);
    expect(find.textContaining('Followed automatically'), findsOneWidget);
    await tester.tap(find.widgetWithText(ActionChip, 'Demo Express'));
    expect(carrier.text, 'Demo Express');
  });

  testWidgets('without followed carriers there is only the text field', (tester) async {
    final carrier = await _pump(tester, const []);
    expect(find.byType(ActionChip), findsNothing);
    expect(find.textContaining('Followed automatically'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Kerry');
    expect(carrier.text, 'Kerry');
  });
}

Future<TextEditingController> _pump(WidgetTester tester, List<String> followed) async {
  final carrier = TextEditingController();
  addTearDown(carrier.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [parcelCarriersProvider.overrideWith((ref) async => followed)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ParcelCarrierField(controller: carrier)),
      ),
    ),
  );
  await tester.pumpUntilSettled();
  return carrier;
}
