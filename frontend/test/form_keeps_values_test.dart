import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_product_form_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  testWidgets('editing a product keeps a category the app does not list', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(() => SettingsStub('en')),
          productDetailProvider('lamp').overrideWithValue(
            AsyncData(
              ProductModel.fromJson(const {
                'id': 'lamp',
                'name': 'Lamp',
                'category': 'Garden',
                'price': 100,
                'stock': 2,
              }),
            ),
          ),
        ],
        child: const _App(home: SellerProductFormScreen(productId: 'lamp')),
      ),
    );
    await tester.pumpUntilSettled();
    final category = find.byType(DropdownButtonFormField<String>, skipOffstage: false);
    expect(tester.widget<DropdownButtonFormField<String>>(category).initialValue, 'Garden');
  });

  testWidgets('saving a profile sends the edits and keeps the rest', (tester) async {
    Map<String, dynamic>? saved;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(() => SettingsStub('en')),
          authProvider.overrideWith(() => _RecordingAuth((body) => saved = body)),
        ],
        child: const _App(home: ProfileScreen()),
      ),
    );
    await tester.pumpUntilSettled();
    await tester.scrollUntilVisible(find.byKey(AppWidgetKeys.profileEditButton), 200);
    await tester.tap(find.byKey(AppWidgetKeys.profileEditButton));
    await tester.pumpUntilSettled();
    final page = find.byType(Scrollable).first;
    final name = find.widgetWithText(TextField, 'Name');
    await tester.scrollUntilVisible(name, -200, scrollable: page);
    await tester.enterText(name, 'Grace');
    await tester.scrollUntilVisible(find.text('Save Profile'), 200, scrollable: page);
    await tester.tap(find.text('Save Profile'));
    await tester.pumpUntilSettled();

    expect(saved, {
      'name': 'Grace',
      'lastname': 'Lovelace',
      'age': 36,
      'gender': 'Female',
      'profile_image': '',
    });
    expect(find.byKey(AppWidgetKeys.profileEditButton, skipOffstage: false), findsOneWidget);
  });
}

class _App extends StatelessWidget {
  const _App({required this.home});

  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

class _RecordingAuth extends Auth {
  _RecordingAuth(this._save);

  final void Function(Map<String, dynamic>) _save;

  @override
  AuthState build() => Authenticated(
    .fromJson(const {
      'id': 'ada',
      'name': 'Ada',
      'lastname': 'Lovelace',
      'email': 'ada@example.test',
      'age': 36,
      'gender': 'Female',
      'profile_image': '',
      'role': ['customer'],
    }),
  );

  @override
  Future<void> updateProfile(Map<String, dynamic> body) async => _save(body);
}
