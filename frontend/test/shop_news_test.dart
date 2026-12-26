import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/content_report_widgets.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_preferences.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_news.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/shop_news_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_news_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/shop_news_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_news_section.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:ecommerce_frontend/l10n/app_localizations_th.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  testWidgets('a seller sends news until the week is used up', (tester) async {
    final repository = _FakeShopNews();
    await _pump(tester, repository, const ShopNewsScreen());

    await tester.enterText(find.byKey(AppWidgetKeys.shopNewsText), 'Hi');
    await tester.tap(find.byKey(AppWidgetKeys.shopNewsSend));
    await tester.pumpUntilSettled();
    expect(find.text('Write 5 to 300 characters'), findsOneWidget);
    expect(repository.items, isEmpty);

    await tester.enterText(find.byKey(AppWidgetKeys.shopNewsText), 'New mugs on Friday');
    await tester.tap(find.byKey(AppWidgetKeys.shopNewsSend));
    await tester.pumpUntilSettled();
    expect(find.widgetWithText(ListTile, 'New mugs on Friday'), findsOneWidget);
    expect(find.text('You sent all messages for these 7 days'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(AppWidgetKeys.shopNewsSend)).enabled, isFalse);

    await tester.tap(find.byTooltip('Remove this message?'));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Remove'));
    await tester.pumpUntilSettled();
    expect(find.widgetWithText(ListTile, 'New mugs on Friday'), findsNothing);
  });

  for (final (name, auth, reportable) in [
    ('a customer can report', SignedInAuthStub.new, true),
    ('a visitor only reads', SignedOutAuthStub.new, false),
  ]) {
    testWidgets('$name news on the shop page', (tester) async {
      final repository = _FakeShopNews()..items.add(_news('New mugs on Friday'));
      await _pump(tester, repository, const ShopNewsSection(sellerKey: 'shop'), auth: auth);
      expect(find.text('New mugs on Friday'), findsOneWidget);
      expect(find.byType(ContentReportButton), reportable ? findsOneWidget : findsNothing);
    });
  }

  test('a notice names the shop in the reader\'s language and opens its product', () {
    final notice = AppNotificationModel.fromJson(const {
      'id': 'n1',
      'type': 'shop_news',
      'title': 'News from Mug House',
      'body': 'New mugs on Friday',
      'created_at': '2026-12-27T00:00:00Z',
      'data': {'shop': 'Mug House', 'seller_id': 's1', 'product_id': 'p1'},
    });
    expect(notificationText(AppLocalizationsTh(), notice), (
      'ข่าวสารจาก Mug House',
      'New mugs on Friday',
    ));
    expect(notice.productIdToOpen, 'p1');
  });

  test('the switch is on until the customer turns it off', () {
    final preferences = PushPreferences.fromJson(const {'orders': true});
    expect(preferences.shopNews, isTrue);
    expect(
      preferences.withCategory(.shopNews, enabled: false).toJson(),
      containsPair('shop_news', false),
    );
  });
}

ShopNews _news(String text) =>
    ShopNews(id: 'n1', sellerId: 'shop', text: text, createdAt: .utc(2026, 12, 27));

Future<void> _pump(
  WidgetTester tester,
  ShopNewsRepository repository,
  Widget child, {
  Auth Function() auth = SignedInAuthStub.new,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(auth),
        appSettingsProvider.overrideWith(() => SettingsStub('en')),
        shopNewsRepositoryProvider.overrideWithValue(repository),
        sellerProductsProvider.overrideWithBuild((_, _) => const PagedList<ProductModel>([])),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

class _FakeShopNews implements ShopNewsRepository {
  final items = <ShopNews>[];

  @override
  Future<List<ShopNews>> ofShop(String sellerKey) => .value(items);

  @override
  Future<ShopNewsOverview> mine() =>
      .value(ShopNewsOverview(items: [...items], leftThisWeek: items.isEmpty ? 1 : 0));

  @override
  Future<void> send(String text, {String? productId}) async => items.add(_news(text));

  @override
  Future<void> remove(String id) async => items.removeWhere((item) => item.id == id);
}
