import 'dart:async';

import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_storefront_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_storefront_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('loads public storefront without requesting authenticated follow status', () async {
    final repository = FakeSellerStorefrontRepository();
    final container = ProviderContainer(
      overrides: [sellerStorefrontRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    final storefront = await container.read(sellerStorefrontProvider('seller-1').future);

    expect(storefront.profile.shopName, 'Demo Store');
    expect(storefront.products.items.single.id, 'product-1');
    expect(storefront.bestsellers?.items.single.id, 'product-1');
    expect(storefront.newest?.items.single.id, 'product-1');
    expect(storefront.vouchers.single.code, 'FOLLOW10');
    expect(storefront.followStatus, isNull);
    expect(repository.profileCalls, 1);
    expect(repository.productCalls, 3);
    expect(repository.productSorts, ['bestseller', 'newest', 'newest']);
    expect(repository.followStatusCalls, 0);
  });

  test('the rating filter stays while sorting and can be taken off', () async {
    final repository = FakeSellerStorefrontRepository();
    final container = ProviderContainer.test(
      overrides: [sellerStorefrontRepositoryProvider.overrideWithValue(repository)],
    )..listen(sellerStorefrontProvider('seller-1'), (_, _) {});
    await container.read(sellerStorefrontProvider('seller-1').future);
    repository.productMinRatings.clear();
    container.read(sellerStorefrontProvider('seller-1').notifier)
      ..setMinRating(4)
      ..setSort('price_asc')
      ..setMinRating(null);
    await pumpEventQueue();

    expect(repository.productMinRatings, [4, 4, null]);
    expect(container.read(sellerStorefrontProvider('seller-1')).requireValue.minRating, isNull);
  });

  test('product seller summary does not load catalog or vouchers', () async {
    final repository = FakeSellerStorefrontRepository();
    final container = ProviderContainer(
      overrides: [sellerStorefrontRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    final summary = await container.read(productSellerSummaryProvider('seller-1').future);

    expect(summary.profile.shopName, 'Demo Store');
    expect(summary.followStatus, isNull);
    expect(repository.profileCalls, 1);
    expect(repository.productCalls, 0);
    expect(repository.voucherCalls, 0);
  });

  test('product seller summary follows without loading the full storefront', () async {
    final repository = FakeSellerStorefrontRepository();
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_AuthenticatedAuthNotifier.new),
        sellerStorefrontRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final provider = productSellerSummaryProvider('seller-1');
    final initial = await container.read(provider.future);
    expect(initial.followStatus?.following, isFalse);

    await container.read(provider.notifier).toggleFollow();

    final updated = container.read(provider).requireValue;
    expect(updated.followStatus?.following, isTrue);
    expect(updated.profile.followerCount, 5);
    expect(repository.followCalls, 1);
    expect(repository.productCalls, 0);
    expect(repository.voucherCalls, 0);
  });

  test('following still works after the shop was loaded again', () async {
    final repository = FakeSellerStorefrontRepository();
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_AuthenticatedAuthNotifier.new),
        sellerStorefrontRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final provider = productSellerSummaryProvider('seller-1');
    final initial = await container.read(provider.future);
    expect(initial.followStatus?.following, isFalse);

    container.invalidate(productSellerSummaryProvider('seller-1'));
    await container.read(productSellerSummaryProvider('seller-1').future);
    await container.read(provider.notifier).toggleFollow();

    final updated = container.read(provider).requireValue;
    expect(updated.followStatus?.following, isTrue);
    expect(updated.profile.followerCount, 5);
    expect(repository.followCalls, 1);
    expect(repository.productCalls, 0);
    expect(repository.voucherCalls, 0);
  });

  test('following page updates notification preference per shop', () async {
    final repository = FakeSellerStorefrontRepository();
    final container = ProviderContainer(
      overrides: [sellerStorefrontRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    final initial = await container.read(followingSellersProvider.future);
    expect(initial.items.single.notificationsEnabled, isFalse);

    await container
        .read(followingSellersProvider.notifier)
        .setNotifications('seller-1', enabled: true);

    expect(
      container.read(followingSellersProvider).requireValue.items.single.notificationsEnabled,
      isTrue,
    );
    expect(repository.notificationPreference, isTrue);
  });

  test('late product response does not overwrite a completed follow', () async {
    final repository = FakeSellerStorefrontRepository();
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_AuthenticatedAuthNotifier.new),
        sellerStorefrontRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    final provider = sellerStorefrontProvider('seller-1');
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(provider.future);

    repository.productGate = Completer<void>();
    container.read(provider.notifier).setPage(1);
    await Future<void>.delayed(.zero);
    await container.read(provider.notifier).toggleFollow();
    expect(repository.followCalls, 1);
    expect(container.read(provider).requireValue.followStatus?.following, isTrue);
    repository.productGate!.complete();
    while (container.read(provider).requireValue.productsLoading) {
      await Future<void>.delayed(.zero);
    }

    final value = container.read(provider).requireValue;
    expect(value.followStatus?.following, isTrue);
    expect(value.profile.followerCount, 5);
  });

  for (final width in [320.0, 412.0]) {
    testWidgets(
      'storefront header keeps the shop name readable at ${width.toInt()} px while following',
      (tester) async {
        tester.view.physicalSize = Size(width, 915);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final container = ProviderContainer(
          overrides: [
            authProvider.overrideWith(_AuthenticatedAuthNotifier.new),
            sellerStorefrontRepositoryProvider.overrideWithValue(FakeSellerStorefrontRepository()),
          ],
        );
        addTearDown(container.dispose);
        final provider = sellerStorefrontProvider('seller-1');
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);
        await container.read(provider.future);
        await container.read(provider.notifier).toggleFollow();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: SellerProfileHeader(
                    sellerKey: 'seller-1',
                    onFollow: () {},
                    onNotifications: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpUntilSettled();

        // Following shows both the follow button and the alerts bell, which
        // previously squeezed the name column until the name broke mid-word.
        expect(find.byIcon(Icons.notifications_off_outlined), findsOneWidget);
        final name = tester.renderObject<RenderParagraph>(find.text('Demo Store'));
        expect(name.didExceedMaxLines, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('seller profile parser keeps only public storefront projection', () {
    final profile = SellerProfileModel.fromJson({
      'id': 'profile-1',
      'seller_id': 'seller-1',
      'slug': 'demo-store-12345678',
      'shop_name': 'Demo Store',
      'description': 'Local products',
      'location': 'Bangkok',
      'status': 'active',
      'verified': true,
      'preferred': false,
      'follower_count': 42,
      'product_count': 9,
      'joined_at': '2026-07-23T00:00:00Z',
      'email': 'must-not-be-modeled@example.test',
    });

    expect(profile.verified, isTrue);
    expect(profile.followerCount, 42);
    expect(profile.productCount, 9);
    expect(profile.joinedAt, DateTime.utc(2026, 7, 23));
  });
}

class FakeSellerStorefrontRepository implements SellerStorefrontRepository {
  Completer<void>? productGate;
  int profileCalls = 0;
  int productCalls = 0;
  int followStatusCalls = 0;
  int voucherCalls = 0;
  int followCalls = 0;
  bool? notificationPreference;
  final productSorts = <String>[];
  final productMinRatings = <int?>[];

  @override
  Future<SellerProfileModel> profile(String sellerKey) async {
    profileCalls++;
    return const SellerProfileModel(
      id: 'profile-1',
      sellerId: 'seller-1',
      slug: 'demo-store-12345678',
      shopName: 'Demo Store',
      status: 'active',
      verified: true,
      preferred: false,
      followerCount: 4,
      productCount: 1,
      joinedAt: null,
    );
  }

  @override
  Future<ProductPageModel> products(
    String sellerKey, {
    int page = 1,
    int limit = 24,
    String search = '',
    String category = '',
    String sort = 'newest',
    int? minRating,
  }) async {
    productCalls++;
    productSorts.add(sort);
    productMinRatings.add(minRating);
    if (productCalls > 3) {
      await productGate?.future;
    }
    return const ProductPageModel(
      items: [
        ProductModel(
          id: 'product-1',
          sellerId: 'seller-1',
          sellerName: 'Demo Store',
          name: 'Product',
          description: 'Description',
          price: 99,
          stock: 5,
          category: 'Food',
          images: [],
        ),
      ],
      meta: PageMetaModel(
        page: 1,
        limit: 24,
        total: 1,
        totalPages: 1,
        hasNext: false,
        hasPrevious: false,
      ),
    );
  }

  @override
  Future<List<ShopVoucherModel>> vouchers(String sellerKey) async {
    voucherCalls++;
    return const [
      ShopVoucherModel(
        id: 'coupon-1',
        code: 'FOLLOW10',
        description: 'Follower reward',
        discountType: 'percent',
        discountValue: 10,
        minSpendSatang: 10000,
        endsAt: null,
      ),
    ];
  }

  @override
  Future<SellerFollowStatusModel> followStatus(String sellerKey) async {
    followStatusCalls++;
    return const SellerFollowStatusModel(
      sellerId: 'seller-1',
      following: false,
      notificationsEnabled: false,
      followerCount: 4,
    );
  }

  @override
  Future<SellerFollowStatusModel> follow(String sellerKey) async {
    followCalls++;
    return const SellerFollowStatusModel(
      sellerId: 'seller-1',
      following: true,
      notificationsEnabled: false,
      followerCount: 5,
    );
  }

  @override
  Future<SellerFollowStatusModel> unfollow(String sellerKey) async {
    return const SellerFollowStatusModel(
      sellerId: 'seller-1',
      following: false,
      notificationsEnabled: false,
      followerCount: 4,
    );
  }

  @override
  Future<SellerFollowStatusModel> setNotifications(String sellerKey, {required bool enabled}) {
    notificationPreference = enabled;
    return .value(
      SellerFollowStatusModel(
        sellerId: 'seller-1',
        following: true,
        notificationsEnabled: enabled,
        followerCount: 4,
      ),
    );
  }

  @override
  Future<FollowedSellerPageModel> followedSellers({int page = 1, int limit = 50}) async {
    return FollowedSellerPageModel(
      items: [FollowedSellerModel(profile: await profile('seller-1'), notificationsEnabled: false)],
    );
  }
}

class _AuthenticatedAuthNotifier extends Auth {
  @override
  AuthState build() => const Authenticated(
    UserModel(
      id: 'customer-1',
      name: 'Test',
      lastname: 'Customer',
      age: 25,
      gender: 'Other',
      email: 'test@example.com',
      role: ['customer'],
    ),
  );
}
