import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';

abstract interface class SellerStorefrontRepository {
  Future<SellerProfileModel> profile(String sellerKey);

  Future<ProductPageModel> products(
    String sellerKey, {
    int page = 1,
    int limit = 24,
    String search = '',
    String category = '',
    String sort = 'newest',
  });

  Future<List<ShopVoucherModel>> vouchers(String sellerKey);

  Future<SellerFollowStatusModel> followStatus(String sellerKey);

  Future<SellerFollowStatusModel> follow(String sellerKey);

  Future<SellerFollowStatusModel> unfollow(String sellerKey);

  Future<SellerFollowStatusModel> setNotifications(
    String sellerKey, {
    required bool enabled,
  });

  Future<FollowedSellerPageModel> followedSellers({
    int page = 1,
    int limit = 50,
  });
}
