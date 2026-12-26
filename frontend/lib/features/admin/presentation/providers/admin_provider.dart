import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_moderation_filters.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_user_status.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/reported_content.dart';
import 'package:ecommerce_frontend/features/admin/domain/repositories/admin_repository.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/entities/flash_sale_model.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_question_model.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'admin_provider.g.dart';

@Riverpod(keepAlive: true)
AdminRepository adminRepository(Ref ref) => AdminRepositoryImpl(ref.watch(dioProvider));

@Riverpod(keepAlive: true)
Future<Map<String, dynamic>> adminStats(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(adminRepositoryProvider).stats();
}

/// Maximum admin search length; the API rejects longer searches.
const adminSearchMaxLength = 100;

/// The search applied on the server to every admin list; blank lists all.
@Riverpod(keepAlive: true)
class AdminSearch extends _$AdminSearch {
  @override
  String build() {
    ref.watch(sessionEpochProvider);
    return '';
  }

  /// Applies [value]; the lists reload from their first page when it changes.
  void apply(String value) {
    final next = value.trim();
    if (next != state) state = next;
  }
}

/// The account status the admin user list is narrowed to on the server.
@Riverpod(keepAlive: true)
class AdminUserStatusFilter extends _$AdminUserStatusFilter {
  @override
  AdminUserStatus build() {
    ref.watch(sessionEpochProvider);
    return .all;
  }

  /// Narrows the list; it reloads from its first page when this changes.
  void select(AdminUserStatus status) {
    if (status != state) state = status;
  }
}

/// Every account matching the admin search and status, a page at a time.
@Riverpod(keepAlive: true)
class AdminUsers extends _$AdminUsers with PagedListNotifierMixin<UserModel> {
  @override
  Future<PagedList<UserModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(adminRepositoryProvider)
      ..watch(adminSearchProvider)
      ..watch(adminUserStatusFilterProvider);
    return firstPage();
  }

  @override
  Future<PagedList<UserModel>> fetchPage(int page) => ref
      .read(adminRepositoryProvider)
      .users(
        page: page,
        search: ref.read(adminSearchProvider),
        status: ref.read(adminUserStatusFilterProvider),
      );

  @override
  Object keyOf(UserModel item) => item.id;
}

/// Every product matching the admin search, a page at a time.
@Riverpod(keepAlive: true)
class AdminProducts extends _$AdminProducts with PagedListNotifierMixin<ProductModel> {
  @override
  Future<PagedList<ProductModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(adminRepositoryProvider)
      ..watch(adminSearchProvider);
    return firstPage();
  }

  @override
  Future<PagedList<ProductModel>> fetchPage(int page) =>
      ref.read(adminRepositoryProvider).products(page: page, search: ref.read(adminSearchProvider));

  @override
  Object keyOf(ProductModel item) => item.id;
}

/// Every order matching the admin search, a page at a time.
@Riverpod(keepAlive: true)
class AdminOrders extends _$AdminOrders with PagedListNotifierMixin<OrderModel> {
  @override
  Future<PagedList<OrderModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(adminRepositoryProvider)
      ..watch(adminSearchProvider);
    return firstPage();
  }

  @override
  Future<PagedList<OrderModel>> fetchPage(int page) =>
      ref.read(adminRepositoryProvider).orders(page: page, search: ref.read(adminSearchProvider));

  @override
  Object keyOf(OrderModel item) => item.id;
}

class AdminMutationState {
  const AdminMutationState({
    this.isRunning = false,
    this.successSerial = 0,
    this.errorSerial = 0,
    this.error,
  });

  final bool isRunning;
  final int successSerial;
  final int errorSerial;
  final Object? error;
}

@Riverpod(keepAlive: true)
class AdminMutation extends _$AdminMutation {
  @override
  AdminMutationState build() {
    ref.watch(sessionEpochProvider);
    return const AdminMutationState();
  }

  Future<void> setBanned(String userId, {required bool banned}) =>
      _run(() => ref.read(adminRepositoryProvider).setBanned(userId, banned: banned));

  Future<void> approveSeller(String userId) =>
      _run(() => ref.read(adminRepositoryProvider).approveSeller(userId));

  Future<void> deleteProduct(String productId) =>
      _run(() => ref.read(adminRepositoryProvider).deleteProduct(productId));

  Future<void> _run(AsyncCallback request) async {
    if (state.isRunning) return;
    state = AdminMutationState(
      isRunning: true,
      successSerial: state.successSerial,
      errorSerial: state.errorSerial,
    );
    try {
      await request();
      if (!ref.mounted) return;
      ref.invalidate(adminStatsProvider);
      ref.invalidate(adminUsersProvider);
      ref.invalidate(adminProductsProvider);
      ref.invalidate(adminOrdersProvider);
      state = AdminMutationState(
        successSerial: state.successSerial + 1,
        errorSerial: state.errorSerial,
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = AdminMutationState(
        successSerial: state.successSerial,
        errorSerial: state.errorSerial + 1,
        error: error,
      );
    }
  }
}

/// The ticket status the support queue is narrowed to on the server.
@Riverpod(keepAlive: true)
class AdminTicketStatusFilter extends _$AdminTicketStatusFilter {
  @override
  AdminTicketFilter build() {
    ref.watch(sessionEpochProvider);
    return .all;
  }

  void select(AdminTicketFilter filter) {
    if (filter != state) state = filter;
  }
}

/// The refund status the refund queue is narrowed to on the server.
@Riverpod(keepAlive: true)
class AdminRefundStatusFilter extends _$AdminRefundStatusFilter {
  @override
  AdminRefundFilter build() {
    ref.watch(sessionEpochProvider);
    return .all;
  }

  void select(AdminRefundFilter filter) {
    if (filter != state) state = filter;
  }
}

/// The report status the report queue shows.
@Riverpod(keepAlive: true)
class AdminReportStatusFilter extends _$AdminReportStatusFilter {
  @override
  AdminReportFilter build() {
    ref.watch(sessionEpochProvider);
    return .open;
  }

  void select(AdminReportFilter filter) {
    if (filter != state) state = filter;
  }
}

/// The status the flash sale list is narrowed to on the server.
@Riverpod(keepAlive: true)
class AdminFlashSaleStatusFilter extends _$AdminFlashSaleStatusFilter {
  @override
  AdminFlashSaleFilter build() {
    ref.watch(sessionEpochProvider);
    return .all;
  }

  void select(AdminFlashSaleFilter filter) {
    if (filter != state) state = filter;
  }
}

/// Support tickets with the chosen status, a page at a time.
@Riverpod(keepAlive: true)
class AdminSupportTickets extends _$AdminSupportTickets
    with PagedListNotifierMixin<SupportTicketModel> {
  @override
  Future<PagedList<SupportTicketModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(adminRepositoryProvider)
      ..watch(adminTicketStatusFilterProvider);
    return firstPage();
  }

  @override
  Future<PagedList<SupportTicketModel>> fetchPage(int page) => ref
      .read(adminRepositoryProvider)
      .supportTickets(page: page, filter: ref.read(adminTicketStatusFilterProvider));

  @override
  Object keyOf(SupportTicketModel item) => item.id;
}

/// Refund requests with the chosen status, a page at a time.
@Riverpod(keepAlive: true)
class AdminRefunds extends _$AdminRefunds with PagedListNotifierMixin<RefundRequestModel> {
  @override
  Future<PagedList<RefundRequestModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(adminRepositoryProvider)
      ..watch(adminRefundStatusFilterProvider);
    return firstPage();
  }

  @override
  Future<PagedList<RefundRequestModel>> fetchPage(int page) => ref
      .read(adminRepositoryProvider)
      .refundRequests(page: page, filter: ref.read(adminRefundStatusFilterProvider));

  @override
  Object keyOf(RefundRequestModel item) => item.id;
}

/// Product questions matching the admin search, a page at a time.
@Riverpod(keepAlive: true)
class AdminQuestions extends _$AdminQuestions with PagedListNotifierMixin<ProductQuestionModel> {
  @override
  Future<PagedList<ProductQuestionModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(adminRepositoryProvider)
      ..watch(adminSearchProvider);
    return firstPage();
  }

  @override
  Future<PagedList<ProductQuestionModel>> fetchPage(int page) => ref
      .read(adminRepositoryProvider)
      .questions(page: page, search: ref.read(adminSearchProvider));

  @override
  Object keyOf(ProductQuestionModel item) => item.id;
}

/// Reported reviews and questions with the chosen status, most reported first.
@Riverpod(keepAlive: true)
class AdminReports extends _$AdminReports with PagedListNotifierMixin<ReportedContentModel> {
  @override
  Future<PagedList<ReportedContentModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(adminRepositoryProvider)
      ..watch(adminReportStatusFilterProvider);
    return firstPage();
  }

  @override
  Future<PagedList<ReportedContentModel>> fetchPage(int page) => ref
      .read(adminRepositoryProvider)
      .reports(page: page, filter: ref.read(adminReportStatusFilterProvider));

  @override
  Object keyOf(ReportedContentModel item) => '${item.target.apiValue}:${item.targetId}';
}

/// Which returns the admin Returns tab shows.
@Riverpod(keepAlive: true)
class AdminReturnStatusFilter extends _$AdminReturnStatusFilter {
  @override
  AdminReturnFilter build() {
    ref.watch(sessionEpochProvider);
    return .open;
  }

  void select(AdminReturnFilter filter) {
    if (filter != state) state = filter;
  }
}

/// Every shop's returns with the chosen status, a page at a time.
@Riverpod(keepAlive: true)
class AdminReturns extends _$AdminReturns with PagedListNotifierMixin<ReturnRequestModel> {
  @override
  Future<PagedList<ReturnRequestModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(adminRepositoryProvider)
      ..watch(adminReturnStatusFilterProvider);
    return firstPage();
  }

  @override
  Future<PagedList<ReturnRequestModel>> fetchPage(int page) => ref
      .read(adminRepositoryProvider)
      .returns(page: page, filter: ref.read(adminReturnStatusFilterProvider));

  @override
  Object keyOf(ReturnRequestModel item) => item.id;
}

/// Every seller's flash sales with the chosen status, a page at a time.
@Riverpod(keepAlive: true)
class AdminFlashSales extends _$AdminFlashSales with PagedListNotifierMixin<FlashSaleModel> {
  @override
  Future<PagedList<FlashSaleModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(adminRepositoryProvider)
      ..watch(adminFlashSaleStatusFilterProvider);
    return firstPage();
  }

  @override
  Future<PagedList<FlashSaleModel>> fetchPage(int page) => ref
      .read(adminRepositoryProvider)
      .flashSales(page: page, filter: ref.read(adminFlashSaleStatusFilterProvider));

  @override
  Object keyOf(FlashSaleModel item) => item.id;
}

/// A reported item to act on: its type and id.
typedef ReportedContentTarget = ({ContentReportTarget target, String id});

/// What the last finished moderation action did, for its message.
enum AdminModerationAction {
  ticketReplied,
  ticketUpdated,
  refundApproved,
  refundRejected,
  refundRechecked,
  questionRemoved,
  flashSaleCancelled,
  reportsDismissed,
  reviewRemoved,
  reviewPhotoRemoved,
  reviewReplyRemoved,
  chatMessageRemoved,
  shopNewsRemoved,
}

class AdminModerationState {
  const AdminModerationState({
    this.runningId,
    this.successSerial = 0,
    this.lastAction,
    this.errorSerial = 0,
    this.error,
  });

  /// The ticket, refund, question or sale being changed, if any.
  final String? runningId;
  final int successSerial;
  final AdminModerationAction? lastAction;
  final int errorSerial;
  final Object? error;

  bool get isRunning => runningId != null;
}

/// Support, refund, question and flash sale actions. One runs at a time;
/// each refreshes its list and bumps a serial the tabs listen to.
@Riverpod(keepAlive: true)
class AdminModeration extends _$AdminModeration {
  @override
  AdminModerationState build() {
    ref.watch(sessionEpochProvider);
    return const AdminModerationState();
  }

  AdminRepository get _repository => ref.read(adminRepositoryProvider);

  Future<void> replyTicket(String ticketId, String message) => _run(
    ticketId,
    .ticketReplied,
    () => _repository.replyTicket(ticketId, message.trim()),
    () => ref.invalidate(adminSupportTicketsProvider),
  );

  Future<void> updateTicket(String ticketId, {required String status, required String priority}) =>
      _run(
        ticketId,
        .ticketUpdated,
        () => _repository.updateTicket(ticketId, status: status, priority: priority),
        () => ref.invalidate(adminSupportTicketsProvider),
      );

  Future<void> resolveRefund(String refundId, AdminRefundDecision decision, String note) => _run(
    refundId,
    decision == .approve ? .refundApproved : .refundRejected,
    () => _repository.resolveRefund(refundId, decision, note),
    () => ref.invalidate(adminRefundsProvider),
  );

  Future<void> recheckRefund(String refundId) => _run(
    refundId,
    .refundRechecked,
    () => _repository.recheckRefund(refundId),
    () => ref.invalidate(adminRefundsProvider),
  );

  Future<void> removeQuestion(String questionId, {ContentReportReason reason = .other}) => _run(
    questionId,
    .questionRemoved,
    () => _repository.removeQuestion(questionId, reason: reason),
    () => ref
      ..invalidate(adminQuestionsProvider)
      ..invalidate(adminReportsProvider),
  );

  Future<void> dismissReports(ContentReportTarget target, String targetId) => _run(
    targetId,
    .reportsDismissed,
    () => _repository.dismissReports(target, targetId),
    () => ref.invalidate(adminReportsProvider),
  );

  /// Removes a reported review, question, chat message or shop message.
  Future<void> removeReported(ReportedContentTarget item, ContentReportReason reason) =>
      switch (item.target) {
        .question => removeQuestion(item.id, reason: reason),
        .review => _run(
          item.id,
          .reviewRemoved,
          () => _repository.removeReview(item.id, reason),
          () => ref.invalidate(adminReportsProvider),
        ),
        .chatMessage => _run(
          item.id,
          .chatMessageRemoved,
          () => _repository.removeChatMessage(item.id, reason),
          () => ref.invalidate(adminReportsProvider),
        ),
        .shopNews => _run(
          item.id,
          .shopNewsRemoved,
          () => _repository.removeShopNews(item.id, reason),
          () => ref.invalidate(adminReportsProvider),
        ),
      };

  Future<void> removeReviewPhoto(String reviewId, String url, ContentReportReason reason) => _run(
    reviewId,
    .reviewPhotoRemoved,
    () => _repository.removeReviewPhoto(reviewId, url, reason),
    () => ref.invalidate(adminReportsProvider),
  );

  Future<void> removeReviewReply(String reviewId, ContentReportReason reason) => _run(
    reviewId,
    .reviewReplyRemoved,
    () => _repository.removeReviewReply(reviewId, reason),
    () => ref.invalidate(adminReportsProvider),
  );

  Future<void> cancelFlashSale(String saleId) => _run(
    saleId,
    .flashSaleCancelled,
    () => _repository.cancelFlashSale(saleId),
    () => ref.invalidate(adminFlashSalesProvider),
  );

  Future<void> _run(
    String id,
    AdminModerationAction action,
    AsyncCallback request,
    VoidCallback refresh,
  ) async {
    if (state.isRunning) return;
    state = AdminModerationState(
      runningId: id,
      successSerial: state.successSerial,
      lastAction: state.lastAction,
      errorSerial: state.errorSerial,
    );
    try {
      await request();
      if (!ref.mounted) return;
      refresh();
      state = AdminModerationState(
        successSerial: state.successSerial + 1,
        lastAction: action,
        errorSerial: state.errorSerial,
      );
    } catch (error) {
      if (!ref.mounted) return;
      // A refusal can mean the item changed meanwhile: reload it.
      refresh();
      state = AdminModerationState(
        successSerial: state.successSerial,
        lastAction: state.lastAction,
        errorSerial: state.errorSerial + 1,
        error: error,
      );
    }
  }
}

void refreshAdmin(WidgetRef ref) {
  ref.invalidate(adminStatsProvider);
  ref.invalidate(adminUsersProvider);
  ref.invalidate(adminProductsProvider);
  ref.invalidate(adminOrdersProvider);
  ref.invalidate(adminSupportTicketsProvider);
  ref.invalidate(adminRefundsProvider);
  ref.invalidate(adminQuestionsProvider);
  ref.invalidate(adminReportsProvider);
  ref.invalidate(adminFlashSalesProvider);
}
