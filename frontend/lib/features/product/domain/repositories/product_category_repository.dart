import 'package:ecommerce_frontend/features/product/domain/entities/product_category.dart';

/// Reads the categories, in the order to show them.
// ignore: one_member_abstracts
abstract interface class ProductCategoryRepository {
  Future<List<ProductCategory>> list();
}
