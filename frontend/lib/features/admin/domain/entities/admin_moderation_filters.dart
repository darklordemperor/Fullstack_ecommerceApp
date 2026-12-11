/// Report statuses the admin report queue shows.
enum AdminReportFilter {
  open('open'),
  dismissed('dismissed'),
  actioned('actioned');

  const AdminReportFilter(this.apiValue);

  /// The `status` query value.
  final String apiValue;
}

/// Support ticket statuses an admin narrows the queue to.
enum AdminTicketFilter {
  all(''),
  open('open'),
  inProgress('in_progress'),
  resolved('resolved'),
  closed('closed');

  const AdminTicketFilter(this.apiValue);

  /// The `status` query value; empty lists every ticket.
  final String apiValue;
}

/// Ticket statuses and priorities an admin can set.
abstract final class AdminTicketValues {
  static const statuses = ['open', 'in_progress', 'resolved', 'closed'];
  static const priorities = ['low', 'normal', 'high', 'urgent'];
}

/// Refund request statuses an admin narrows the queue to.
enum AdminRefundFilter {
  all(''),
  pending('pending'),
  manualReview('manual_review'),
  processing('approved_pending_provider'),
  providerFailed('provider_failed'),
  completed('completed'),
  rejected('rejected');

  const AdminRefundFilter(this.apiValue);

  /// The `status` query value; empty lists every request.
  final String apiValue;
}

/// Flash sale statuses an admin narrows the list to (the API filter).
enum AdminFlashSaleFilter {
  all('all'),
  active('active'),
  scheduled('scheduled'),
  ended('ended'),
  cancelled('cancelled');

  const AdminFlashSaleFilter(this.apiValue);

  final String apiValue;
}

/// Which returns the admin list shows: still open (oldest update first, so
/// stuck returns lead), closed, or every one.
enum AdminReturnFilter {
  open('open'),
  closed('closed'),
  all('all');

  const AdminReturnFilter(this.apiValue);

  final String apiValue;
}

/// An admin's refund decision.
enum AdminRefundDecision {
  approve('approved_pending_provider'),
  reject('rejected');

  const AdminRefundDecision(this.apiValue);

  final String apiValue;
}
