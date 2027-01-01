/// Why an order was cancelled before it was paid. The customer picks one of
/// [choices]; the API sets the others.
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

  /// Null without a reason; one this app does not know yet reads as [other].
  static OrderCancelReason? fromApi(Object? value) => switch (value) {
    final String name when name.isNotEmpty => values.firstWhere(
      (reason) => reason.wireName == name,
      orElse: () => other,
    ),
    _ => null,
  };
}
