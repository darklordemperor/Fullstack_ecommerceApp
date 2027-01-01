import 'dart:typed_data';

import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/address/domain/entities/address_model.dart';
import 'package:ecommerce_frontend/features/address/domain/repositories/address_repository.dart';
import 'package:ecommerce_frontend/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/domain/repositories/auth_repository.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/buy_again.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/domain/repositories/cart_repository.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/checkout/data/payment_presenter.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/checkout_result.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/shipping_quote.dart';
import 'package:ecommerce_frontend/features/checkout/domain/repositories/shipping_repository.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/shipping_quote_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/domain/repositories/growth_repository.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/home/domain/entities/tab_badge_counts.dart';
import 'package:ecommerce_frontend/features/home/domain/repositories/tab_badge_repository.dart';
import 'package:ecommerce_frontend/features/home/presentation/providers/tab_badges_provider.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_filter.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/domain/repositories/order_repository.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/points/domain/entities/points_models.dart';
import 'package:ecommerce_frontend/features/points/presentation/providers/points_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/quantity_discount.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/product_repository.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_storefront_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/providers/voucher_provider.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'voucher_fakes.dart';

/// Signs in, adds a product, checks out and views the order. Shared by the
/// widget test and the device test.
Future<void> runCustomerJourney(WidgetTester tester) async {
  FlutterSecureStorage.setMockInitialValues({});
  tester.view.physicalSize = const Size(1920, 1080);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final cartRepository = _JourneyCartRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(const _JourneyAuthRepository()),
        productRepositoryProvider.overrideWithValue(const _JourneyProductRepository()),
        cartRepositoryProvider.overrideWithValue(cartRepository),
        tabBadgeRepositoryProvider.overrideWithValue(const _JourneyTabBadges()),
        paymentPresenterProvider.overrideWithValue(const _NoopPaymentPresenter()),
        shippingRepositoryProvider.overrideWithValue(const _JourneyShippingRepository()),
        pointsWalletProvider.overrideWith((ref) async => const PointsWallet(balance: 20)),
        voucherRepositoryProvider.overrideWithValue(FakeVoucherRepository()),
        orderRepositoryProvider.overrideWithValue(const _JourneyOrderRepository()),
        addressRepositoryProvider.overrideWithValue(const _JourneyAddressRepository()),
        growthRepositoryProvider.overrideWithValue(const _JourneyGrowthRepository()),
        sellerStorefrontRepositoryProvider.overrideWithValue(const _JourneySellerRepository()),
      ],
      child: const ShopApp(),
    ),
  );

  await _pumpUntilFound(tester, find.byKey(AppWidgetKeys.loginSubmitButton));
  await tester.enterText(find.byKey(AppWidgetKeys.loginEmailField), 'customer@example.com');
  await tester.enterText(find.byKey(AppWidgetKeys.loginPasswordField), 'abc12345');
  await tester.tap(find.byKey(AppWidgetKeys.loginSubmitButton));

  await _pumpUntilFound(tester, find.byKey(AppWidgetKeys.productCard(_product.id)));
  await tester.tap(find.byKey(AppWidgetKeys.productCard(_product.id)));
  await _pumpUntilFound(tester, find.byKey(AppWidgetKeys.productAddToCartButton));
  await tester.tap(find.byKey(AppWidgetKeys.productAddToCartButton));
  await _pumpUntilFound(tester, find.text('Added to cart'));

  await tester.pump(const Duration(seconds: 4));
  await tester.pageBack();
  await _pumpUntilFound(tester, find.byKey(AppWidgetKeys.navCartTab));
  await tester.tap(find.byKey(AppWidgetKeys.navCartTab));

  final lineId = '${_product.id}:';
  await _pumpUntilFound(tester, find.byKey(AppWidgetKeys.cartLineCheckbox(lineId)));
  await tester.tap(find.byKey(AppWidgetKeys.cartLineCheckbox(lineId)));
  await tester.pump();
  await tester.ensureVisible(find.byKey(AppWidgetKeys.cartCheckoutButton));
  await tester.pump();
  await tester.tap(find.byKey(AppWidgetKeys.cartCheckoutButton));

  await _pumpUntilFound(tester, find.byKey(AppWidgetKeys.checkoutPlaceOrderButton));
  // Placing the order waits for the shipping quote.
  await _pumpUntilFound(tester, find.text('Free'));
  await tester.tap(find.byKey(AppWidgetKeys.checkoutPlaceOrderButton));

  await _pumpUntilFound(tester, find.text('Order Details'));
  expect(find.text('Mechanical Keyboard'), findsOneWidget);
  expect(cartRepository.confirmedPaymentReferences, ['mock-payment-e2e']);
  expect(
    cartRepository.checkoutAddressId,
    'address-e2e-1',
    reason: 'checkout should deliver to the default book entry',
  );
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder, {int maxPumps = 120}) async {
  for (int pump = 0; pump < maxPumps; pump++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 500));
      return;
    }
  }
  fail('Timed out waiting for the expected widget.');
}

const _product = ProductModel(
  id: 'product-e2e-1',
  sellerId: 'seller-e2e-1',
  sellerName: 'Keyboard Shop',
  name: 'Mechanical Keyboard',
  description: 'A deterministic integration-test product.',
  price: 1290,
  stock: 10,
  category: 'Electronics',
  images: [],
);

const _customer = UserModel(
  id: 'customer-e2e-1',
  name: 'Customer',
  lastname: 'Example',
  age: 28,
  gender: 'Other',
  email: 'customer@example.com',
  role: ['customer'],
  address: 'Bangkok, Thailand',
);

final _order = OrderModel(
  id: 'order-e2e-1',
  customerName: _customer.fullName,
  sellerId: _product.sellerId,
  sellerName: _product.sellerName,
  items: const [
    OrderItemModel(name: 'Mechanical Keyboard', quantity: 1, priceSatang: 129000, image: ''),
  ],
  totalSatang: 129000,
  subtotalSatang: 129000,
  status: 'paid',
  paymentStatus: 'paid',
  deliveryAddress: 'Bangkok, Thailand',
  shippingMethod: 'standard',
  createdAt: .utc(2026, 11, 5),
);

class _JourneyAuthRepository implements AuthRepository {
  const _JourneyAuthRepository();

  @override
  Future<({String refreshToken, String token, UserModel user})> login(
    String email,
    String password, {
    String? twoFactorCode,
  }) async => (token: 'test-token', refreshToken: 'test-refresh-token', user: _customer);

  @override
  Future<UserModel> me() async => _customer;

  @override
  Future<void> requestPasswordReset(String email) async {}

  @override
  Future<void> resetPassword(String email, String code, String newPassword) async {}

  @override
  Future<void> requestEmailVerification() async {}

  @override
  Future<UserModel> verifyEmail(String code) async => _customer;

  @override
  Future<void> deleteAccount(String password) async {}

  @override
  Future<void> logout(String refreshToken) async {}

  @override
  Future<UserModel> register(Map<String, dynamic> body) async => _customer;

  @override
  Future<UserModel> updateProfile(Map<String, dynamic> body) async => _customer;

  @override
  Future<void> applySeller(String shopName, String shopLocation, String taxPayerNumber) async {}

  @override
  Future<({String refreshToken, String token, UserModel user})> changePassword(
    String currentPassword,
    String newPassword,
  ) async => (token: 'test-token', refreshToken: 'test-refresh-token', user: _customer);

  @override
  Future<void> requestEmailChange(String newEmail, String password) => throw UnimplementedError();

  @override
  Future<UserModel> confirmEmailChange(String code) => throw UnimplementedError();
}

class _JourneyProductRepository implements ProductRepository {
  const _JourneyProductRepository();

  @override
  Future<ProductPageModel> list({
    String? category,
    String? search,
    String? sort,
    double? minPrice,
    double? maxPrice,
    int? minRating,
    int? page,
    int? limit,
  }) async => const ProductPageModel(items: [_product], meta: .empty);

  @override
  Future<ProductModel> detail(String id) async => _product;

  @override
  Future<ProductModel> create(Map<String, dynamic> body) => throw UnimplementedError();

  @override
  Future<void> delete(String id) => throw UnimplementedError();

  @override
  Future<ProductModel> update(String id, Map<String, dynamic> body) => throw UnimplementedError();

  @override
  Future<ProductModel> own(String id) => throw UnimplementedError();

  @override
  Future<ProductModel> copy(String id, {required String name}) => throw UnimplementedError();

  @override
  Future<int> changeMany(List<String> ids, {bool? hidden, String? category}) =>
      throw UnimplementedError();

  @override
  Future<void> setHidden(String id, {required bool hidden}) => throw UnimplementedError();

  @override
  Future<void> setQuantityDiscount(String id, QuantityDiscount? discount) async {}

  @override
  Future<void> schedule(String id, DateTime publishAt) => throw UnimplementedError();
}

class _JourneyCartRepository implements CartRepository {
  @override
  Future<CartModel> saveForLater(CartLineSelection line) => throw UnsupportedError('not used');

  @override
  Future<CartModel> moveToCart(CartLineSelection line) => throw UnsupportedError('not used');

  @override
  Future<CartModel> removeSaved(CartLineSelection line) => throw UnsupportedError('not used');

  @override
  Future<BuyAgainResult> buyAgain(String orderId) => throw UnsupportedError('not used');

  CartModel _cart = const CartModel(id: 'cart-e2e-1', items: []);
  final List<String> confirmedPaymentReferences = [];
  String? checkoutAddressId;

  @override
  Future<CartModel> get() async => _cart;

  @override
  Future<CartModel> add(String productId, int quantity, {String? variantId}) async {
    _cart = CartModel(
      id: _cart.id,
      items: [
        CartItemModel(
          productId: _product.id,
          sellerId: _product.sellerId,
          sellerName: _product.sellerName,
          name: _product.name,
          price: _product.price,
          image: '',
          quantity: quantity,
        ),
      ],
    );
    return _cart;
  }

  @override
  Future<CheckoutResult> checkout(
    List<CartLineSelection> lines,
    String idempotencyKey, {
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
    Map<String, String> notes = const {},
    int points = 0,
  }) async {
    checkoutAddressId = addressId;
    _cart = CartModel(id: _cart.id, items: const []);
    return CheckoutResult(
      checkoutId: 'checkout-e2e-1',
      orderIds: const ['order-e2e-1'],
      ordersCreated: 1,
      cart: _cart,
      payment: const PaymentSession(
        provider: 'mock',
        clientSecret: 'mock-secret',
        reference: 'mock-payment-e2e',
        status: 'pending',
        isMock: true,
      ),
    );
  }

  @override
  Future<void> confirmMockPayment(String reference) async {
    confirmedPaymentReferences.add(reference);
  }

  @override
  Future<CartModel> clear() async {
    _cart = CartModel(id: _cart.id, items: const []);
    return _cart;
  }

  @override
  Future<CartModel> remove(String productId, {String? variantId}) async => _cart;

  @override
  Future<CartModel> update(String productId, int quantity, {String? variantId}) async => _cart;

  @override
  Future<CheckoutResult> buyNow(
    String productId,
    int quantity,
    String idempotencyKey, {
    String? variantId,
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
    String note = '',
    int points = 0,
  }) => throw UnimplementedError();
}

class _NoopPaymentPresenter implements PaymentPresenter {
  const _NoopPaymentPresenter();

  @override
  Future<void> present(PaymentSession session) async {}
}

class _JourneyShippingRepository implements ShippingRepository {
  const _JourneyShippingRepository();

  @override
  Future<ShippingQuote> quote(List<ShippingQuoteLine> lines) async =>
      const ShippingQuote(sellers: [], shippingSatang: 0);
}

class _JourneyOrderRepository implements OrderRepository {
  const _JourneyOrderRepository();

  @override
  Future<PagedList<OrderModel>> list({
    int page = 1,
    OrderFilter filter = const OrderFilter(),
  }) async => PagedList([_order]);

  @override
  Future<OrderModel> detail(String id) async => _order;

  @override
  Future<void> confirmReceived(String orderId) => throw UnimplementedError();

  @override
  Future<void> changeAddress(String orderId, String addressId) => throw UnimplementedError();

  @override
  Future<CheckoutInventoryStatus> checkoutStatus(String orderId) async {
    return CheckoutInventoryStatus(
      checkoutId: 'checkout-1',
      orderId: orderId,
      paymentStatus: 'paid',
      paymentProvider: 'test',
      reservationStatus: 'committed',
      expiresAt: null,
      updatedAt: .utc(2026),
      reservations: const [],
    );
  }

  @override
  Future<PaymentSession> retryPayment(String orderId) =>
      throw UnsupportedError('Paid orders cannot be paid again');

  @override
  Future<List<String>> cancel(String orderId, {OrderCancelReason? reason}) =>
      throw UnsupportedError('Paid orders cannot be cancelled');

  @override
  Future<Uint8List> receipt(String orderId, {required String language}) async =>
      .fromList('%PDF-1.7'.codeUnits);
}

class _JourneyGrowthRepository implements GrowthRepository {
  const _JourneyGrowthRepository();

  @override
  Future<NotificationPageModel> notifications() async =>
      const NotificationPageModel(items: [], meta: .empty, unreadCount: 0);

  @override
  Future<List<ProductModel>> recentlyViewed() async => const [];

  @override
  Future<void> recordView(String productId) async {}

  @override
  Future<bool> isWishlisted(String productId) async => false;

  @override
  Future<ReviewPageModel> reviews(
    String productId, {
    int page = 1,
    ReviewOrder order = .newest,
    ReviewFilter filter = const ReviewFilter(),
  }) async => const ReviewPageModel(items: [], meta: .empty, average: 0, count: 0);

  @override
  Future<ReviewEligibilityModel> reviewEligibility(String productId) async =>
      const ReviewEligibilityModel(eligible: false, reason: 'not_delivered');

  @override
  Future<List<ProductModel>> wishlist() async => const [];

  @override
  Future<void> addWishlist(String productId) => throw UnimplementedError();

  @override
  Future<void> removeWishlist(String productId) => throw UnimplementedError();

  @override
  Future<bool> isWaitingForRestock(String productId) async => false;

  @override
  Future<void> subscribeRestockAlert(String productId) => throw UnimplementedError();

  @override
  Future<void> unsubscribeRestockAlert(String productId) => throw UnimplementedError();

  @override
  Future<void> submitReview(
    String productId,
    int rating,
    String title,
    String body, {
    List<String> photos = const [],
  }) => throw UnimplementedError();

  @override
  Future<CouponQuoteModel> quoteCoupon(String code, List<CouponQuoteLineModel> lines) =>
      throw UnimplementedError();

  @override
  Future<CouponStackQuoteModel> quoteCouponStack(
    CouponSelectionModel selection,
    List<CouponQuoteLineModel> lines,
  ) => throw UnimplementedError();

  @override
  Future<void> markNotificationRead(String id) => throw UnimplementedError();

  @override
  Future<void> markAllNotificationsRead() => throw UnimplementedError();

  @override
  Future<PagedList<SupportTicketModel>> supportTickets({int page = 1}) async => const PagedList([]);

  @override
  Future<void> createSupportTicket(String subject, String category, String message) =>
      throw UnimplementedError();

  @override
  Future<void> replySupportTicket(String id, String message) => throw UnimplementedError();

  @override
  Future<void> sendSupportPhoto(String id, Uint8List bytes, String fileName) =>
      throw UnimplementedError();

  @override
  Future<PagedList<RefundRequestModel>> refundRequests({int page = 1}) async => const PagedList([]);

  @override
  Future<void> createRefundRequest(String orderId, String reason) => throw UnimplementedError();
}

class _JourneySellerRepository implements SellerStorefrontRepository {
  const _JourneySellerRepository();

  @override
  Future<SellerProfileModel> profile(String sellerKey) async => const SellerProfileModel(
    id: 'seller-profile-e2e-1',
    sellerId: 'seller-e2e-1',
    slug: 'keyboard-shop',
    shopName: 'Keyboard Shop',
    status: 'approved',
    verified: true,
    preferred: false,
    followerCount: 0,
    productCount: 1,
    joinedAt: null,
  );

  @override
  Future<SellerFollowStatusModel> followStatus(String sellerKey) async =>
      const SellerFollowStatusModel(
        sellerId: 'seller-e2e-1',
        following: false,
        notificationsEnabled: false,
        followerCount: 0,
      );

  @override
  Future<ProductPageModel> products(
    String sellerKey, {
    int page = 1,
    int limit = 24,
    String search = '',
    String category = '',
    String sort = 'newest',
    int? minRating,
  }) async => const ProductPageModel(items: [_product], meta: .empty);

  @override
  Future<List<ShopVoucherModel>> vouchers(String sellerKey) async => const [];

  @override
  Future<SellerFollowStatusModel> follow(String sellerKey) => throw UnimplementedError();

  @override
  Future<SellerFollowStatusModel> unfollow(String sellerKey) => throw UnimplementedError();

  @override
  Future<SellerFollowStatusModel> setNotifications(String sellerKey, {required bool enabled}) =>
      throw UnimplementedError();

  @override
  Future<FollowedSellerPageModel> followedSellers({int page = 1, int limit = 50}) async =>
      const FollowedSellerPageModel(items: []);
}

class _JourneyAddressRepository implements AddressRepository {
  const _JourneyAddressRepository();

  static const _home = AddressModel(
    id: 'address-e2e-1',
    recipientName: 'Journey Customer',
    phone: '0812345678',
    line1: '1 Integration Rd',
    subdistrict: 'Khlong Toei',
    district: 'Khlong Toei',
    province: 'Bangkok',
    postalCode: '10110',
    isDefault: true,
  );

  @override
  Future<List<AddressModel>> list() async => const [_home];

  @override
  Future<AddressModel> create(AddressDraft draft) async => _home;

  @override
  Future<AddressModel> update(String id, AddressDraft draft) async => _home;

  @override
  Future<List<AddressModel>> delete(String id) async => const [];

  @override
  Future<List<AddressModel>> setDefault(String id) async => const [_home];
}

class _JourneyTabBadges implements TabBadgeRepository {
  const _JourneyTabBadges();

  @override
  Future<TabBadgeCounts> counts() async => const TabBadgeCounts();
}
