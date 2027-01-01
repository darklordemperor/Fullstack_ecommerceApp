import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';

enum OrderTimelineStage { placed, paid, processing, shipped, delivered, cancelled, refunded }

/// One stage of an order's progress. [at] is null when the stage is not
/// reached yet, or was reached before the API recorded its time.
final class OrderTimelineStep {
  const OrderTimelineStep({required this.stage, required this.reached, this.at});

  final OrderTimelineStage stage;
  final bool reached;
  final DateTime? at;
}

const _fulfilmentRank = {
  'pending_payment': 0,
  'paid': 1,
  'processing': 2,
  'shipped': 3,
  'delivered': 4,
  'refunded': 4,
};

/// The stages to show for [order]: placed → paid → processing → shipped →
/// delivered, a cancelled order stopping at the stage it had reached, and a
/// refund appended to the stages before it.
List<OrderTimelineStep> orderTimeline(OrderModel order) {
  final placed = OrderTimelineStep(stage: .placed, reached: true, at: order.createdAt);
  if (order.status == 'cancelled') {
    return [
      placed,
      // A shop can cancel an order that is paid already.
      if (order.paidAt case final at?) OrderTimelineStep(stage: .paid, reached: true, at: at),
      if (order.processingAt case final at?)
        OrderTimelineStep(stage: .processing, reached: true, at: at),
      OrderTimelineStep(stage: .cancelled, reached: true, at: order.cancelledAt),
    ];
  }
  final rank = _fulfilmentRank[order.status] ?? 0;
  final refunded = order.status == 'refunded';
  bool reachedBy(DateTime? at, int stageRank) =>
      at != null || (refunded ? false : rank >= stageRank);
  final steps = [
    placed,
    OrderTimelineStep(stage: .paid, reached: order.paidAt != null || rank >= 1, at: order.paidAt),
    OrderTimelineStep(
      stage: .processing,
      reached: reachedBy(order.processingAt, 2),
      at: order.processingAt,
    ),
    OrderTimelineStep(stage: .shipped, reached: reachedBy(order.shippedAt, 3), at: order.shippedAt),
    OrderTimelineStep(
      stage: .delivered,
      reached: reachedBy(order.deliveredAt, 4),
      at: order.deliveredAt,
    ),
  ];
  if (!refunded) return steps;
  return [
    ...steps.where((step) => step.reached),
    if (order.cancelledAt case final at?)
      OrderTimelineStep(stage: .cancelled, reached: true, at: at),
    OrderTimelineStep(stage: .refunded, reached: true, at: order.refundedAt),
  ];
}
