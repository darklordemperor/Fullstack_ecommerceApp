import 'package:meta/meta.dart';

/// The page a tapped push notification opens, read from its data.
@immutable
sealed class PushTarget {
  const PushTarget();

  /// A notification about a product (`product_id`) opens the product, or for a
  /// seller whose stock runs low the form that changes it; a reminder of the
  /// cart opens the cart; points and vouchers about to expire open their page; an
  /// order update opens that order (`order_id`) or the order list; anything
  /// else opens the notification inbox.
  factory PushTarget.fromData(Map<String, String> data) {
    final productId = data['product_id']?.trim() ?? '';
    final type = data['type'] ?? '';
    if (type == 'cart_reminder') return const CartPushTarget();
    if (type == 'points_expiring') return const PointsPushTarget();
    if (type == 'vouchers_expiring') return const VouchersPushTarget();
    if (productId.isNotEmpty) {
      return type == 'low_stock' ? LowStockPushTarget(productId) : ProductPushTarget(productId);
    }
    if (!_orderTypes.contains(type)) return const NotificationsPushTarget();
    final orderId = data['order_id']?.trim() ?? '';
    if (orderId.isNotEmpty) return OrderPushTarget(orderId);
    return const OrdersPushTarget();
  }

  static const _orderTypes = {'payment', 'shipment', 'refund', 'order_late', 'order_cancelled'};
}

final class ProductPushTarget extends PushTarget {
  const ProductPushTarget(this.productId);

  final String productId;

  @override
  bool operator ==(Object other) => other is ProductPushTarget && other.productId == productId;

  @override
  int get hashCode => productId.hashCode;
}

final class LowStockPushTarget extends PushTarget {
  const LowStockPushTarget(this.productId);

  final String productId;

  @override
  bool operator ==(Object other) => other is LowStockPushTarget && other.productId == productId;

  @override
  int get hashCode => productId.hashCode;
}

final class OrderPushTarget extends PushTarget {
  const OrderPushTarget(this.orderId);

  final String orderId;

  @override
  bool operator ==(Object other) => other is OrderPushTarget && other.orderId == orderId;

  @override
  int get hashCode => orderId.hashCode;
}

final class OrdersPushTarget extends PushTarget {
  const OrdersPushTarget();
}

final class CartPushTarget extends PushTarget {
  const CartPushTarget();
}

final class PointsPushTarget extends PushTarget {
  const PointsPushTarget();
}

final class VouchersPushTarget extends PushTarget {
  const VouchersPushTarget();
}

final class NotificationsPushTarget extends PushTarget {
  const NotificationsPushTarget();
}
