import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_lists.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_user_status_filter_bar.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  testWidgets('an empty account list still offers the status filter', (tester) async {
    await _pump(tester, const AdminUsersList(page: PagedList([])));

    expect(find.byType(AdminEmptyList), findsOneWidget);
    expect(find.byType(AdminUserStatusFilterBar), findsOneWidget);
  });

  testWidgets('removing a product asks first', (tester) async {
    final product = ProductModel.fromJson(const {
      'id': 'p1',
      'name': 'Teapot',
      'price': 120,
      'seller_name': 'Tea shop',
    });
    await _pump(tester, AdminProductsList(page: PagedList([product])));
    expect(find.text('Teapot'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpUntilSettled();
    expect(find.byType(AlertDialog), findsOneWidget);
  });
}

Future<void> _pump(WidgetTester tester, Widget list) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appSettingsProvider.overrideWith(() => SettingsStub('en'))],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: list),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}
