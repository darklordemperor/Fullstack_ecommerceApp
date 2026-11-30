import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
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

class CartStub extends Cart {
  @override
  Future<CartModel> build() async => CartModel.fromJson({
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
          }
        ],
      });
}

class SellerSummaryStub extends ProductSellerSummary {
  @override
  Future<SellerSummaryData> build(String sellerKey) async => SellerSummaryData(
        profile: SellerProfileModel.fromJson({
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
  Future<SellerProfileModel> build() async => SellerProfileModel.fromJson({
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
  Future<List<OrderModel>> list() async => [order];

  @override
  Future<OrderModel> detail(String id) async => order;

  @override
  Future<CheckoutInventoryStatus> checkoutStatus(String orderId) async =>
      CheckoutInventoryStatus.fromJson({
        'order_id': orderId,
        'payment_status': 'paid',
        'reservation_status': 'committed',
        'reservations': [
          {'product_name': product.name, 'quantity': 1, 'status': 'committed'},
        ],
      });
}
