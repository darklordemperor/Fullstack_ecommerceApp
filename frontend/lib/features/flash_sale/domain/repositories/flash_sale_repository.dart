import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/entities/flash_sale_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

abstract interface class FlashSaleRepository {
  /// Products on sale now, the sale ending soonest first.
  Future<List<ProductModel>> activeProducts({int limit = 20});

  /// One page (1-based) of the seller's sales, newest start first.
  Future<PagedList<FlashSaleModel>> sellerSales({int page = 1});
  Future<FlashSaleModel> create(FlashSaleDraft draft);
  Future<FlashSaleModel> cancel(String saleId);
}
