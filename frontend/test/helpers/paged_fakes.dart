import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';

// Paged list providers that serve fixed items as one complete page, without
// a repository or background refresh. Use with `provider.overrideWith(...)`.

class FixedAdminUsers extends AdminUsers {
  FixedAdminUsers(this.items);
  final List<UserModel> items;
  @override
  Future<PagedList<UserModel>> build() async => PagedList(items);
}

class FixedAdminProducts extends AdminProducts {
  FixedAdminProducts(this.items);
  final List<ProductModel> items;
  @override
  Future<PagedList<ProductModel>> build() async => PagedList(items);
}

class FixedAdminOrders extends AdminOrders {
  FixedAdminOrders(this.items);
  final List<OrderModel> items;
  @override
  Future<PagedList<OrderModel>> build() async => PagedList(items);
}

class FixedSellerProducts extends SellerProducts {
  FixedSellerProducts(this.items);
  final List<ProductModel> items;
  @override
  Future<PagedList<ProductModel>> build() async => PagedList(items);
}

class FixedSellerOrders extends SellerOrders {
  FixedSellerOrders(this.items);
  final List<OrderModel> items;
  @override
  Future<PagedList<OrderModel>> build() async => PagedList(items);
}

class FixedRefundRequests extends RefundRequests {
  FixedRefundRequests(this.items);
  final List<RefundRequestModel> items;
  @override
  Future<PagedList<RefundRequestModel>> build() async => PagedList(items);
}
