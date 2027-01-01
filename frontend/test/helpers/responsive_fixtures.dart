import 'dart:typed_data';

import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/features/address/domain/entities/address_model.dart';
import 'package:ecommerce_frontend/features/address/domain/repositories/address_repository.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:ecommerce_frontend/features/home/domain/entities/tab_badge_counts.dart';
import 'package:ecommerce_frontend/features/home/presentation/providers/tab_badges_provider.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_filter.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/domain/repositories/order_repository.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_profile_editor_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';

const product = ProductModel(
  id: 'responsive-product',
  sellerId: 'responsive-seller',
  sellerName: 'A very long seller shop name for responsive layout verification',
  name: 'Premium wireless headphones with a long descriptive product name',
  description: 'A long product description that must remain readable and scrollable.',
  price: 999999.99,
  stock: 99,
  category: 'Electronics',
  images: [],
);

class SignedOutAuthStub extends Auth {
  @override
  AuthState build() => const Unauthenticated();
}

class SettingsStub extends AppSettings {
  SettingsStub(this.language);
  final String language;
  @override
  AppSettingsState build() => AppSettingsState(languageCode: language);
}

/// One product in the cart and three unread notifications.
class TabBadgesStub extends TabBadges {
  @override
  TabBadgeCounts build() => const TabBadgeCounts(cartProducts: 1, unreadNotifications: 3);

  @override
  Future<void> reload() async {}
}

class CartStub extends Cart {
  @override
  Future<CartModel> build() async => .fromJson({
    'id': 'responsive-cart',
    'items': [
      {
        'product_id': product.id,
        'seller_id': product.sellerId,
        'seller_name': product.sellerName,
        'name': product.name,
        'price': product.price,
        'image': '',
        'quantity': 1,
      },
    ],
  });
}

class SellerSummaryStub extends ProductSellerSummary {
  @override
  Future<SellerSummaryData> build(String sellerKey) async => SellerSummaryData(
    profile: .fromJson({
      'id': sellerKey,
      'seller_id': sellerKey,
      'slug': 'test-shop',
      'shop_name': product.sellerName,
      'product_count': 1,
    }),
  );
}

const responsiveUser = UserModel(
  id: 'responsive-user',
  name: 'Long customer given name',
  lastname: 'With a long family name',
  age: 30,
  gender: 'Other',
  email: 'long.customer.address.for.layout.verification@example.com',
  role: ['customer', 'seller'],
  address: 'A long delivery address with building, street, district and postcode.',
  shopName: 'A very long shop name for responsive verification',
  sellerStatus: 'approved',
);

class SignedInAuthStub extends Auth {
  @override
  AuthState build() => const Authenticated(responsiveUser);
}

class StorefrontEditorStub extends SellerProfileEditor {
  @override
  Future<SellerProfileModel> build() async => .fromJson({
    'id': product.sellerId,
    'seller_id': product.sellerId,
    'slug': 'responsive-shop',
    'shop_name': product.sellerName,
    'location': 'A long shop location for responsive verification',
    'shipping_policy': 'Shipping policy with sufficiently long descriptive text.',
  });
}

class OrderRepositoryStub implements OrderRepository {
  OrderRepositoryStub(this.order);
  final OrderModel order;

  @override
  Future<PagedList<OrderModel>> list({
    int page = 1,
    OrderFilter filter = const OrderFilter(),
  }) async => PagedList([order]);

  @override
  Future<OrderModel> detail(String id) async => order;

  @override
  Future<void> confirmReceived(String orderId) => throw UnimplementedError();

  @override
  Future<void> changeAddress(String orderId, String addressId) => throw UnimplementedError();

  @override
  Future<CheckoutInventoryStatus> checkoutStatus(String orderId) async => .fromJson({
    'order_id': orderId,
    'payment_status': 'paid',
    'reservation_status': 'committed',
    'reservations': [
      {'product_name': product.name, 'quantity': 1, 'status': 'committed'},
    ],
  });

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

/// Address book with one complete default entry and one legacy entry that
/// needs review, both long enough to exercise wrapping.
class AddressRepositoryStub implements AddressRepository {
  static const book = [
    AddressModel(
      id: 'addr-home',
      recipientName: 'A customer with a deliberately long recipient name',
      phone: '0812345678',
      line1: '999/99 Long Building Name, Floor 25, Soi Sukhumvit 101/1',
      line2: 'Leave the parcel with the building reception desk',
      subdistrict: 'Bang Chak',
      district: 'Phra Khanong',
      province: 'Bangkok',
      postalCode: '10260',
      isDefault: true,
    ),
    AddressModel(
      id: 'addr-legacy',
      recipientName: 'A customer',
      phone: '',
      line1: 'A long delivery address with building, street, district and postcode.',
      needsReview: true,
    ),
  ];

  @override
  Future<List<AddressModel>> list() async => book;

  @override
  Future<AddressModel> create(AddressDraft draft) async => book.first;

  @override
  Future<AddressModel> update(String id, AddressDraft draft) async => book.first;

  @override
  Future<List<AddressModel>> delete(String id) async => book;

  @override
  Future<List<AddressModel>> setDefault(String id) async => book;
}
