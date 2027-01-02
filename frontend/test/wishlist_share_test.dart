import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/growth/data/repositories/wishlist_share_repository_impl.dart';
import 'package:ecommerce_frontend/features/growth/domain/repositories/wishlist_share_repository.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/wishlist_share_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/shared_wishlist_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/widgets/wishlist_share_panel.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'helpers/settle.dart';

class _Shares implements WishlistShareRepository {
  String? current;
  Exception? failure;
  Exception? stopFailure;
  int made = 0;
  List<ProductModel> items = const [];

  @override
  Future<String?> code() async => current;

  @override
  Future<String> start() async {
    if (failure case final failure?) throw failure;
    return current = 'code${++made}';
  }

  @override
  Future<void> stop() async {
    if (stopFailure case final failure?) throw failure;
    current = null;
  }

  @override
  Future<List<ProductModel>> products(String code) async {
    if (code != current) {
      final request = RequestOptions(path: '/wishlists/$code');
      throw DioException(
        requestOptions: request,
        response: Response(requestOptions: request, statusCode: 404),
        type: .badResponse,
      );
    }
    return items;
  }
}

class _Phone implements MarketplaceShareGateway {
  final sent = <String>[];

  @override
  Future<ShareResult> share({
    required String title,
    required String text,
    required Rect origin,
  }) async {
    sent.add(text);
    return const ShareResult('', .dismissed);
  }
}

void main() {
  late _Shares shares;
  late _Phone phone;
  setUp(() {
    shares = _Shares();
    phone = _Phone();
  });

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          wishlistShareRepositoryProvider.overrideWithValue(shares),
          marketplaceShareGatewayProvider.overrideWithValue(phone),
          marketplaceLinkBuilderProvider.overrideWithValue(
            MarketplaceLinkBuilder(.parse('https://shop.example.test')),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
          home: page,
        ),
      ),
    );
    await tester.pumpUntilSettled();
  }

  testWidgets('makes a link, sends the same one again, and switches it off', (tester) async {
    await show(tester, const Scaffold(body: WishlistSharePanel()));
    expect(find.byKey(AppWidgetKeys.wishlistShareStop), findsNothing);

    await tester.tap(find.byKey(AppWidgetKeys.wishlistShareSend));
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.wishlistShareSend));
    await tester.pumpUntilSettled();
    expect(shares.made, 1);
    expect(phone.sent, hasLength(2));
    expect(phone.sent.last, contains('https://shop.example.test/wishlists/code1'));

    shares.stopFailure = Exception('offline');
    await tester.tap(find.byKey(AppWidgetKeys.wishlistShareStop));
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.wishlistShareStop), findsOneWidget);

    shares.stopFailure = null;
    await tester.tap(find.byKey(AppWidgetKeys.wishlistShareStop));
    await tester.pumpUntilSettled();
    expect(shares.current, isNull);
    expect(find.byKey(AppWidgetKeys.wishlistShareStop), findsNothing);
  });

  testWidgets('the sheet opens above the tab bar', (tester) async {
    await show(
      tester,
      Stack(
        children: [
          Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showWishlistShare(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
          const Align(
            alignment: .bottomCenter,
            child: SizedBox(
              height: 120,
              child: ColoredBox(color: Colors.black, child: Center()),
            ),
          ),
        ],
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.wishlistShareSend).hitTestable(), findsOneWidget);
  });

  testWidgets('a link that cannot be made is not sent', (tester) async {
    shares.failure = Exception('offline');
    await show(tester, const Scaffold(body: WishlistSharePanel()));
    await tester.tap(find.byKey(AppWidgetKeys.wishlistShareSend));
    await tester.pumpUntilSettled();
    expect(phone.sent, isEmpty);
    expect(find.byKey(AppWidgetKeys.wishlistShareStop), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a shared list shows its products, and says when it is gone', (tester) async {
    shares
      ..current = 'abc'
      ..items = [
        .fromJson(const {
          'id': 'p1',
          'name': 'Reading lamp',
          'category': 'Home',
          'price': 450,
          'stock': 3,
          'images': <String>[],
        }),
      ];
    await show(tester, const SharedWishlistScreen(code: 'abc'));
    expect(find.text('Reading lamp'), findsOneWidget);

    await show(tester, const SharedWishlistScreen(code: 'old'));
    expect(find.text('This wishlist is no longer shared'), findsOneWidget);
  });

  testWidgets('the sheet fits a small phone in Thai at 200% text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 560)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    shares.current = 'abc';
    await show(
      tester,
      const Scaffold(body: WishlistSharePanel()),
      locale: const Locale('th'),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });

  test('a private wishlist has no code', () async {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) =>
              handler.resolve(Response(requestOptions: options, data: const {'data': null})),
        ),
      );
    expect(await WishlistShareRepositoryImpl(dio).code(), isNull);
  });
}
