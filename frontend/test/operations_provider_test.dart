import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_user_status.dart';
import 'package:ecommerce_frontend/features/admin/domain/repositories/admin_repository.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_filter.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/inventory_movement.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/restock_demand_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_analytics_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_coupon_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/stock_forecast_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_profile_editor_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/admin_moderation_fakes.dart';

void main() {
  test('restock demand maps each waiting product to its count', () async {
    final repository = _FakeSellerRepository()
      ..demand = const [
        RestockDemandModel(productId: 'serum', productName: 'Serum', waiting: 3),
        RestockDemandModel(productId: 'watch', productName: 'Watch', waiting: 1),
      ];
    final container = ProviderContainer(
      overrides: [sellerRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    expect(await container.read(sellerRestockWaitingProvider.future), {'serum': 3, 'watch': 1});
  });

  test('seller fulfilment sends tracking and exposes success', () async {
    final repository = _FakeSellerRepository();
    final container = ProviderContainer(
      overrides: [sellerRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await container
        .read(sellerFulfillmentProvider.notifier)
        .update('order-1', 'shipped', trackingCarrier: 'Thailand Post', trackingNumber: 'TH123');

    expect(repository.updatedOrderId, 'order-1');
    expect(repository.updatedStatus, 'shipped');
    expect(repository.trackingNumber, 'TH123');
    expect(container.read(sellerFulfillmentProvider).successSerial, 1);
  });

  test('seller can create and pause only owned coupons through repository', () async {
    final repository = _FakeSellerRepository();
    final container = ProviderContainer(
      overrides: [sellerRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final now = DateTime.utc(2026, 7, 23);

    await container
        .read(sellerCouponMutationProvider.notifier)
        .create(
          SellerCouponDraft(
            code: 'shop10',
            description: 'Follower launch offer',
            discountType: 'percent',
            discountValue: 10,
            minSpendSatang: 50000,
            maxUses: 100,
            startsAt: now,
            endsAt: now.add(const Duration(days: 30)),
          ),
        );
    await container.read(sellerCouponMutationProvider.notifier).updateStatus('coupon-1', 'paused');

    expect(repository.createdCouponCode, 'shop10');
    expect(repository.updatedCouponId, 'coupon-1');
    expect(repository.updatedCouponStatus, 'paused');
    expect(container.read(sellerCouponMutationProvider).successSerial, 2);
  });

  test('admin seller approval refresh action exposes success', () async {
    final repository = _FakeAdminRepository();
    final container = ProviderContainer(
      overrides: [adminRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await container.read(adminMutationProvider.notifier).approveSeller('seller-1');

    expect(repository.approvedSellerId, 'seller-1');
    expect(container.read(adminMutationProvider).successSerial, 1);
  });

  test('seller profile editor sends public storefront policy fields', () async {
    final repository = _FakeSellerRepository();
    final container = ProviderContainer(
      overrides: [sellerRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await container.read(sellerProfileEditorProvider.future);

    final saved = await container
        .read(sellerProfileEditorProvider.notifier)
        .save(
          const SellerProfileDraft(
            description: 'Local shop',
            logoUrl: 'https://cdn.example/logo.png',
            bannerUrl: '',
            location: 'Bangkok',
            shippingPolicy: 'Ships within two business days.',
            returnPolicy: 'Returns accepted within seven days.',
          ),
        );

    expect(saved, isTrue);
    expect(repository.updatedProfile?.location, 'Bangkok');
    expect(repository.updatedProfile?.shippingPolicy, contains('two'));
  });
}

class _FakeSellerRepository implements SellerRepository {
  @override
  Future<PagedList<StockForecastModel>> stockForecast({int page = 1}) async => const PagedList([]);

  String? updatedOrderId;
  String? updatedStatus;
  String? trackingNumber;
  String? createdCouponCode;
  String? updatedCouponId;
  String? updatedCouponStatus;
  SellerProfileDraft? updatedProfile;

  @override
  Future<List<String>> parcelCarriers() async => const [];

  @override
  Future<SellerAnalyticsModel> analytics() async => const SellerAnalyticsModel(
    from: null,
    to: null,
    totalProducts: 0,
    lowStockProducts: 0,
    paidOrders: 0,
    unitsSold: 0,
    revenueSatang: 0,
    averageOrderSatang: 0,
    daily: [],
    topProducts: [],
  );

  @override
  Future<PagedList<OrderModel>> orders({
    int page = 1,
    OrderFilter filter = const OrderFilter(),
  }) async => const PagedList([]);

  List<RestockDemandModel> demand = const [];

  @override
  Future<PagedList<RestockDemandModel>> restockDemand({int page = 1}) async => PagedList(demand);

  @override
  Future<List<SellerCouponModel>> coupons() async => const [];

  @override
  Future<InventoryMovementPage> inventoryMovements({int page = 1, int limit = 50}) async {
    return InventoryMovementPage(
      items: const [],
      page: page,
      limit: limit,
      total: 0,
      totalPages: 0,
    );
  }

  @override
  Future<SellerProfileModel> profile() async => _profile;

  @override
  Future<SellerProfileModel> updateProfile(SellerProfileDraft draft) async {
    updatedProfile = draft;
    return _profile;
  }

  @override
  Future<SellerProfileModel> startHoliday(DateTime until, String message) async => _profile;

  @override
  Future<SellerProfileModel> endHoliday() async => _profile;

  @override
  Future<SellerCouponModel> createCoupon(SellerCouponDraft draft) async {
    createdCouponCode = draft.code;
    return _coupon;
  }

  @override
  Future<PagedList<ProductModel>> products({int page = 1}) async => const PagedList([]);

  @override
  Future<Map<String, dynamic>> stats() async => const {};

  @override
  Future<SellerCouponModel> updateCouponStatus(String couponId, String status) async {
    updatedCouponId = couponId;
    updatedCouponStatus = status;
    return _coupon;
  }

  @override
  Future<void> updateFulfillment(
    String orderId,
    String status, {
    String? trackingCarrier,
    String? trackingNumber,
  }) async {
    updatedOrderId = orderId;
    updatedStatus = status;
    this.trackingNumber = trackingNumber;
  }

  @override
  Future<void> cancelOrder(
    String orderId,
    OrderCancelReason reason, {
    List<OrderItemModel> items = const [],
  }) async => updatedStatus = reason.wireName;

  static const _coupon = SellerCouponModel(
    id: 'coupon-1',
    code: 'SHOP10',
    description: 'Follower launch offer',
    status: 'active',
    discountType: 'percent',
    discountValue: 10,
    minSpendSatang: 50000,
    maxUses: 100,
    usedCount: 0,
    endsAt: null,
  );

  static final _profile = SellerProfileModel(
    id: 'profile-1',
    sellerId: 'seller-1',
    slug: 'shop-seller-1',
    shopName: 'Shop',
    status: 'active',
    verified: false,
    preferred: false,
    followerCount: 0,
    productCount: 0,
    joinedAt: .utc(2026),
  );
}

class _FakeAdminRepository with EmptyAdminModerationMixin implements AdminRepository {
  String? approvedSellerId;

  @override
  Future<void> approveSeller(String userId) async {
    approvedSellerId = userId;
  }

  @override
  Future<void> deleteProduct(String productId) async {}

  @override
  Future<PagedList<OrderModel>> orders({int page = 1, String search = ''}) async =>
      const PagedList([]);

  @override
  Future<PagedList<ProductModel>> products({int page = 1, String search = ''}) async =>
      const PagedList([]);

  @override
  Future<void> setBanned(String userId, {required bool banned}) async {}

  @override
  Future<Map<String, dynamic>> stats() async => const {};

  @override
  Future<PagedList<UserModel>> users({
    int page = 1,
    String search = '',
    AdminUserStatus status = .all,
  }) async => const PagedList([]);
}
