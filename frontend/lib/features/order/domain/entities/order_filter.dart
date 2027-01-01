/// Whose orders a list shows: the ones a customer placed or a shop received.
enum OrderListSide { customer, shop }

/// The groups a customer sorts their orders into; each covers order statuses.
enum OrderStatusGroup {
  all([]),
  toPay(['pending_payment']),
  toShip(['paid', 'processing']),
  shipped(['shipped']),
  delivered(['delivered']),
  cancelled(['cancelled']),
  refunded(['refunded']);

  const OrderStatusGroup(this.statuses);

  /// The API's statuses; none means every order.
  final List<String> statuses;
}

/// Which orders of a list to show; empty shows all of them.
class OrderFilter {
  const OrderFilter({this.search = '', this.group = .all});

  /// Words from a product, the other side's name, the tracking or the order
  /// number.
  final String search;
  final OrderStatusGroup group;

  bool get isEmpty => search.isEmpty && group == .all;
}
