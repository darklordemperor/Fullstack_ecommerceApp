import 'package:meta/meta.dart';

/// The page a tapped push notification opens, read from its data.
@immutable
sealed class PushTarget {
  const PushTarget();

  /// A notification about a product (`product_id`) opens the product; an
  /// order update opens that order (`order_id`) or the order list; anything
  /// else opens the notification inbox.
  factory PushTarget.fromData(Map<String, String> data) {
    final productId = data['product_id']?.trim() ?? '';
    if (productId.isNotEmpty) return ProductPushTarget(productId);
    final type = data['type'] ?? '';
    if (!_orderTypes.contains(type)) return const NotificationsPushTarget();
    final orderId = data['order_id']?.trim() ?? '';
    if (orderId.isNotEmpty) return OrderPushTarget(orderId);
    return const OrdersPushTarget();
  }

  static const _orderTypes = {'payment', 'shipment', 'refund'};
}

final class ProductPushTarget extends PushTarget {
  const ProductPushTarget(this.productId);

  final String productId;

  @override
  bool operator ==(Object other) => other is ProductPushTarget && other.productId == productId;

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

final class NotificationsPushTarget extends PushTarget {
  const NotificationsPushTarget();
}
