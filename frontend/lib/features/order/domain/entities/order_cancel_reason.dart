/// Why an order was cancelled. The customer picks one of [choices] before
/// paying, the shop one of [shopChoices] after; the API sets the others.
enum OrderCancelReason {
  changedMind('changed_mind'),
  wrongItem('wrong_item'),
  wrongAddress('wrong_address'),
  foundCheaper('found_cheaper'),
  shippingCost('shipping_cost'),
  paymentProblem('payment_problem'),
  other('other'),
  expired('expired'),
  paymentFailed('payment_failed'),
  outOfStock('out_of_stock'),
  cannotDeliver('cannot_deliver'),
  wrongPrice('wrong_price'),
  customerAsked('customer_asked'),
  notGiven('not_given');

  const OrderCancelReason(this.wireName);

  final String wireName;

  static const choices = [
    changedMind,
    wrongItem,
    wrongAddress,
    foundCheaper,
    shippingCost,
    paymentProblem,
    other,
  ];

  static const shopChoices = [outOfStock, cannotDeliver, wrongPrice, customerAsked];

  /// Null without a reason; one this app does not know yet reads as [other].
  static OrderCancelReason? fromApi(Object? value) => switch (value) {
    final String name when name.isNotEmpty => values.firstWhere(
      (reason) => reason.wireName == name,
      orElse: () => other,
    ),
    _ => null,
  };
}
