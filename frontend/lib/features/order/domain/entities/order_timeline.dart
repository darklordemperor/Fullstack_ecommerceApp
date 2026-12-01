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
/// delivered, a cancelled order stopping after placed, and a refund appended
/// to the stages the order had reached.
List<OrderTimelineStep> orderTimeline(OrderModel order) {
  final placed = OrderTimelineStep(
    stage: OrderTimelineStage.placed,
    reached: true,
    at: order.createdAt,
  );
  if (order.status == 'cancelled') {
    return [
      placed,
      OrderTimelineStep(stage: OrderTimelineStage.cancelled, reached: true, at: order.cancelledAt),
    ];
  }
  final rank = _fulfilmentRank[order.status] ?? 0;
  final refunded = order.status == 'refunded';
  bool reachedBy(DateTime? at, int stageRank) =>
      at != null || (refunded ? false : rank >= stageRank);
  final steps = [
    placed,
    OrderTimelineStep(
      stage: OrderTimelineStage.paid,
      reached: order.paidAt != null || rank >= 1,
      at: order.paidAt,
    ),
    OrderTimelineStep(
      stage: OrderTimelineStage.processing,
      reached: reachedBy(order.processingAt, 2),
      at: order.processingAt,
    ),
    OrderTimelineStep(
      stage: OrderTimelineStage.shipped,
      reached: reachedBy(order.shippedAt, 3),
      at: order.shippedAt,
    ),
    OrderTimelineStep(
      stage: OrderTimelineStage.delivered,
      reached: reachedBy(order.deliveredAt, 4),
      at: order.deliveredAt,
    ),
  ];
  if (!refunded) return steps;
  return [
    ...steps.where((step) => step.reached),
    OrderTimelineStep(stage: OrderTimelineStage.refunded, reached: true, at: order.refundedAt),
  ];
}
