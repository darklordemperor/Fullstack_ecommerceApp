import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

/// Domain contract for platform administration reads and moderation actions.
abstract interface class AdminRepository {
  Future<Map<String, dynamic>> stats();
  Future<List<UserModel>> users();
  Future<List<ProductModel>> products();
  Future<List<OrderModel>> orders();
  Future<void> setBanned(String userId, {required bool banned});
  Future<void> approveSeller(String userId);
  Future<void> deleteProduct(String productId);
}
