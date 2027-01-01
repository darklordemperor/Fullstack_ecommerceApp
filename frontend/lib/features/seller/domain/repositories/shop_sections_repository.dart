import 'package:ecommerce_frontend/features/seller/domain/entities/shop_sections_model.dart';

/// Domain contract for how shops arrange the top of their page.
abstract interface class ShopSectionsRepository {
  Future<ShopSectionsView> ofShop(String sellerKey);

  Future<ShopSectionsModel> mine();

  Future<ShopSectionsModel> save(ShopSectionsModel sections);
}
