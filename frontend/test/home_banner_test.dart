import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/home/data/repositories/home_banner_repository_impl.dart';
import 'package:ecommerce_frontend/features/home/domain/entities/home_banner.dart';
import 'package:ecommerce_frontend/features/home/domain/repositories/home_banner_repository.dart';
import 'package:ecommerce_frontend/features/home/presentation/providers/home_banner_provider.dart';
import 'package:ecommerce_frontend/features/home/presentation/widgets/home_banner_rail.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Banners implements HomeBannerRepository {
  _Banners(this.items);

  final List<HomeBanner>? items;

  @override
  Future<List<HomeBanner>> showing() async => items ?? (throw StateError('offline'));
}

void main() {
  Future<ProviderContainer> show(
    WidgetTester tester,
    List<HomeBanner>? banners, {
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) async {
    final container = ProviderContainer(
      overrides: [homeBannerRepositoryProvider.overrideWithValue(_Banners(banners))],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          key: ValueKey(banners),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
          home: const Scaffold(
            body: CustomScrollView(slivers: [SliverToBoxAdapter(child: HomeBannerRail())]),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    return container;
  }

  final food = HomeBanner.fromJson(const {
    'title_en': 'Street food week',
    'title_th': 'สัปดาห์อาหารริมทาง',
    'text_en': 'Snacks from every region',
    'text_th': 'ของว่างจากทุกภาค ส่งถึงบ้านคุณทุกวันตลอดทั้งสัปดาห์นี้เท่านั้น',
    'link_type': 'category',
    'link_value': 'Food',
  });

  testWidgets('a banner about a category filters the home page and steps aside', (tester) async {
    final container = await show(tester, [food]);
    expect(find.text('Street food week'), findsOneWidget);
    await tester.tap(find.text('Street food week'));
    await tester.pump();
    expect(container.read(categoryProvider), 'Food');
    expect(find.byKey(AppWidgetKeys.homeBanners), findsNothing);
  });

  testWidgets('without banners, or when they do not load, nothing shows', (tester) async {
    await show(tester, const []);
    expect(find.byKey(AppWidgetKeys.homeBanners), findsNothing);
    await show(tester, null);
    expect(find.byKey(AppWidgetKeys.homeBanners), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('it fits a small phone in Thai at 200% text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(tester, [food, food], locale: const Locale('th'), textScale: 2);
    expect(find.text('สัปดาห์อาหารริมทาง'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('a link this version does not know opens nothing', () async {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.path, '/banners');
            handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'data': [
                    {'title_en': 'New', 'title_th': 'ใหม่', 'link_type': 'game', 'link_value': 'x'},
                  ],
                },
              ),
            );
          },
        ),
      );
    final banners = await HomeBannerRepositoryImpl(dio).showing();
    expect(banners.single.link, HomeBannerLink.none);
    expect(banners.single.title('th'), 'ใหม่');
    expect(banners.single.text('th'), isEmpty);
  });
}
