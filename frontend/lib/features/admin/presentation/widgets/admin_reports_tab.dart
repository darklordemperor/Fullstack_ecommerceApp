import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_moderation_filters.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/reported_content.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_moderation_widgets.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/content_report_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_question_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_photo_widgets.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Reported reviews and questions, most reported first. Reported content
/// stays public until an admin removes it; the author is told the reason.
class AdminReportsTab extends ConsumerWidget {
  const AdminReportsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final reports = ref.watch(adminReportsProvider);
    final filter = ref.watch(adminReportStatusFilterProvider);
    final header = AdminFilterChips(
      options: AdminReportFilter.values,
      keyPrefix: 'admin-report-filter',
      labels: [for (final option in AdminReportFilter.values) _statusLabel(l10n, option)],
      selected: filter,
      onSelected: (option) => ref.read(adminReportStatusFilterProvider.notifier).select(option),
    );
    return reports.when(
      loading: () => const AppSkeletonList(),
      error: (error, _) => AppErrorState(
        message: friendlyError(error, l10n),
        onRetry: () => ref.invalidate(adminReportsProvider),
      ),
      data: (page) => AdminModerationList(
        header: header,
        emptyTitle: l10n.noAdminReports,
        onRefresh: () => ref.refresh(adminReportsProvider.future),
        footer: AppLoadMoreFooter(
          hasMore: page.hasMore,
          loading: page.loadingMore,
          failed: page.loadMoreFailed,
          onLoadMore: () => ref.read(adminReportsProvider.notifier).loadMore(),
        ),
        children: [
          for (final item in page.items)
            AdminReportCard(
              key: AppWidgetKeys.adminReport(item.targetId),
              targetType: item.target.apiValue,
              targetId: item.targetId,
            ),
        ],
      ),
    );
  }

  static String _statusLabel(AppLocalizations l10n, AdminReportFilter filter) => switch (filter) {
    .open => l10n.adminReportStatusOpen,
    .dismissed => l10n.adminReportStatusDismissed,
    .actioned => l10n.adminReportStatusActioned,
  };
}

/// One reported item of the loaded queue page, found by its API type and
/// id: the content as it is now, what reporters said, and the actions.
class AdminReportCard extends ConsumerWidget {
  const AdminReportCard({super.key, required this.targetType, required this.targetId});

  final String targetType;
  final String targetId;

  ReportedContentModel? _reported(List<ReportedContentModel> rows) => rows
      .where((row) => row.target.apiValue == targetType && row.targetId == targetId)
      .firstOrNull;

  /// Most reported first; display order breaks ties.
  static String _reasonsText(AppLocalizations l10n, ReportedContentModel item) =>
      ([
            for (final reason in ContentReportReason.values)
              if ((item.reasons[reason] ?? 0) > 0) reason,
          ]..sort((a, b) => (item.reasons[b] ?? 0).compareTo(item.reasons[a] ?? 0)))
          .map(
            (reason) => '${item.reasons[reason] ?? 0} × ${contentReportReasonLabel(l10n, reason)}',
          )
          .join(' · ');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(
      adminReportsProvider.select((reports) => _reported(reports.value?.items ?? const [])),
    );
    if (item == null) return const SizedBox.shrink();
    final open = ref.watch(adminReportStatusFilterProvider) == .open;
    final busy = ref.watch(adminModerationProvider.select((state) => state.isRunning));
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final review = item.target == .review;

    Future<ContentReportReason?> chooseReason(
      String route,
      String title,
      String message,
      String confirm,
    ) => AdminRemovalDialog.show(
      context,
      routeName: route,
      title: title,
      message: message,
      confirmLabel: confirm,
      initialReason: item.topReason.apiValue,
    );

    final (removeRoute, removeTitle, removeMessage) = switch (item.target) {
      .review => (
        'confirm-admin-review-remove',
        l10n.adminRemoveReviewTitle,
        l10n.adminRemoveReviewMessage,
      ),
      .question => (
        'confirm-admin-question-remove',
        l10n.adminRemoveQuestionTitle,
        l10n.adminRemoveQuestionMessage,
      ),
      .chatMessage => (
        'confirm-admin-chat-message-remove',
        l10n.adminRemoveChatMessageTitle,
        l10n.adminRemoveChatMessageMessage,
      ),
      .shopNews => (
        'confirm-admin-shop-news-remove',
        l10n.adminRemoveShopNewsTitle,
        l10n.adminRemoveShopNewsMessage,
      ),
    };
    // A chat message belongs to a private chat, not to a product page.
    final heading = switch (item.target) {
      .review => l10n.adminReportedReview,
      .question => l10n.adminReportedQuestion,
      .chatMessage => l10n.adminReportedChatMessage,
      .shopNews => l10n.adminReportedShopNews,
    };
    final where = switch (item) {
      _ when item.target == .chatMessage => l10n.adminReportPrivateChat,
      _ when item.target == .shopNews => item.authorName,
      _ when item.productName.isEmpty => item.productId,
      _ => item.productName,
    };

    Future<void> remove() async {
      final reason = await chooseReason(
        removeRoute,
        removeTitle,
        removeMessage,
        l10n.adminRemoveQuestion,
      );
      if (!context.mounted) return;
      if (reason == null) return;
      await ref.read(adminModerationProvider.notifier).removeReported((
        target: item.target,
        id: item.targetId,
      ), reason);
    }

    Future<void> removePhoto(String url) async {
      final reason = await chooseReason(
        'confirm-admin-review-photo-remove',
        l10n.adminRemovePhotoTitle,
        l10n.adminRemovePhotoMessage,
        l10n.adminRemovePhoto,
      );
      if (!context.mounted) return;
      if (reason == null) return;
      await ref
          .read(adminModerationProvider.notifier)
          .removeReviewPhoto(item.targetId, url, reason);
    }

    Future<void> removeReply() async {
      final reason = await chooseReason(
        'confirm-admin-review-reply-remove',
        l10n.adminRemoveReplyTitle,
        l10n.adminRemoveReplyMessage,
        l10n.removeReply,
      );
      if (!context.mounted) return;
      if (reason == null) return;
      await ref.read(adminModerationProvider.notifier).removeReviewReply(item.targetId, reason);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              '$heading · $where',
              style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
            ),
            AppSpace.gapXs,
            if (item.contentMissing)
              Text(l10n.adminReportContentMissing, style: const TextStyle(fontStyle: .italic))
            else if (review) ...[
              Text('${'★' * item.rating} ${item.title}', style: const TextStyle(fontWeight: .w800)),
              Text(item.text),
              Text(l10n.adminReviewBy(item.authorName), style: theme.textTheme.bodySmall),
              if (item.answer case final reply?) ...[
                AppSpace.gapXs,
                Text(l10n.shopReplyLabel, style: const TextStyle(fontWeight: .w800)),
                Text(reply),
                if (open)
                  TextButton.icon(
                    key: AppWidgetKeys.adminRemoveReviewReply(item.targetId),
                    onPressed: busy ? null : removeReply,
                    icon: const Icon(Icons.comments_disabled_outlined),
                    label: Text(l10n.removeReply),
                  ),
              ],
            ] else
              ProductQuestionTile(
                question: item.text,
                askedBy: item.authorName,
                answer: item.answer,
              ),
            if (!item.contentMissing && item.photos.isNotEmpty) ...[
              AppSpace.gapXs,
              ReviewPhotoStrip(
                photoUrls: [for (final photo in item.photos) photo.url],
                thumbnailUrls: [for (final photo in item.photos) photo.thumbnailUrl],
              ),
              if (open && review)
                Wrap(
                  spacing: AppSpace.sm,
                  children: [
                    for (final (index, photo) in item.photos.indexed)
                      TextButton.icon(
                        key: AppWidgetKeys.adminRemoveReviewPhoto(item.targetId, index),
                        onPressed: busy ? null : () => removePhoto(photo.url),
                        icon: const Icon(Icons.hide_image_outlined),
                        label: Text(l10n.adminRemovePhotoNumber(index + 1)),
                      ),
                  ],
                ),
            ],
            AppSpace.gapXs,
            Text(
              l10n.adminReportReasons(item.reportCount, _reasonsText(l10n, item)),
              style: const TextStyle(fontWeight: .w700),
            ),
            for (final note in item.notes)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('“$note”', style: theme.textTheme.bodySmall),
              ),
            if (open)
              OverflowBar(
                alignment: .end,
                spacing: AppSpace.sm,
                children: [
                  TextButton(
                    key: AppWidgetKeys.adminDismissReport(item.targetId),
                    onPressed: busy
                        ? null
                        : () => ref
                              .read(adminModerationProvider.notifier)
                              .dismissReports(item.target, item.targetId),
                    child: Text(l10n.adminDismissReports),
                  ),
                  if (!item.contentMissing)
                    TextButton(
                      key: AppWidgetKeys.adminRemoveReported(item.targetId),
                      onPressed: busy ? null : remove,
                      child: Text(
                        l10n.adminRemoveQuestion,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
