import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_moderation_filters.dart';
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
      keyPrefix: 'admin-report-filter',
      labels: [for (final option in AdminReportFilter.values) _statusLabel(l10n, option)],
      selected: filter.index,
      onSelected: (index) => ref
          .read(adminReportStatusFilterProvider.notifier)
          .select(AdminReportFilter.values[index]),
    );
    return reports.when(
      loading: () => const AppSkeletonList(),
      error: (error, _) => AppErrorState(
        message: friendlyError(error),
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
    AdminReportFilter.open => l10n.adminReportStatusOpen,
    AdminReportFilter.dismissed => l10n.adminReportStatusDismissed,
    AdminReportFilter.actioned => l10n.adminReportStatusActioned,
  };
}

/// One reported item of the loaded queue page, found by its API type and
/// id: the content as it is now, what reporters said, and the actions.
class AdminReportCard extends ConsumerWidget {
  const AdminReportCard({super.key, required this.targetType, required this.targetId});

  final String targetType;
  final String targetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(
      adminReportsProvider.select(
        (reports) => reports.value?.items
            .where((row) => row.target.apiValue == targetType && row.targetId == targetId)
            .firstOrNull,
      ),
    );
    if (item == null) return const SizedBox.shrink();
    final open = ref.watch(adminReportStatusFilterProvider) == AdminReportFilter.open;
    final busy = ref.watch(adminModerationProvider.select((state) => state.isRunning));
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final review = item.target == ContentReportTarget.review;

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
      ContentReportTarget.review => (
        'confirm-admin-review-remove',
        l10n.adminRemoveReviewTitle,
        l10n.adminRemoveReviewMessage,
      ),
      ContentReportTarget.question => (
        'confirm-admin-question-remove',
        l10n.adminRemoveQuestionTitle,
        l10n.adminRemoveQuestionMessage,
      ),
      ContentReportTarget.chatMessage => (
        'confirm-admin-chat-message-remove',
        l10n.adminRemoveChatMessageTitle,
        l10n.adminRemoveChatMessageMessage,
      ),
    };
    // A chat message belongs to a private chat, not to a product page.
    final heading = switch (item.target) {
      ContentReportTarget.review => l10n.adminReportedReview,
      ContentReportTarget.question => l10n.adminReportedQuestion,
      ContentReportTarget.chatMessage => l10n.adminReportedChatMessage,
    };
    final where = item.target == ContentReportTarget.chatMessage
        ? l10n.adminReportPrivateChat
        : (item.productName.isEmpty ? item.productId : item.productName);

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

    // Most reported first; display order breaks ties.
    final reasons =
        ([
              for (final reason in ContentReportReason.values)
                if ((item.reasons[reason] ?? 0) > 0) reason,
            ]..sort((a, b) => (item.reasons[b] ?? 0).compareTo(item.reasons[a] ?? 0)))
            .map((reason) => '${item.reasons[reason]} × ${contentReportReasonLabel(l10n, reason)}')
            .join(' · ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$heading · $where',
              style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
            ),
            AppSpace.gapXs,
            if (item.contentMissing)
              Text(
                l10n.adminReportContentMissing,
                style: const TextStyle(fontStyle: FontStyle.italic),
              )
            else if (review) ...[
              Text(
                '${'★' * item.rating} ${item.title}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(item.text),
              Text(l10n.adminReviewBy(item.authorName), style: theme.textTheme.bodySmall),
            ] else
              ProductQuestionTile(
                question: item.text,
                askedBy: item.authorName,
                answer: item.answer,
              ),
            if (review && !item.contentMissing && item.photos.isNotEmpty) ...[
              AppSpace.gapXs,
              ReviewPhotoStrip(
                photoUrls: [for (final photo in item.photos) photo.url],
                thumbnailUrls: [for (final photo in item.photos) photo.thumbnailUrl],
              ),
              if (open)
                Wrap(
                  spacing: AppSpace.sm,
                  children: [
                    for (final (index, photo) in item.photos.indexed)
                      TextButton.icon(
                        key: AppWidgetKeys.adminRemoveReviewPhoto(item.targetId, index),
                        onPressed: busy ? null : () => removePhoto(photo.url),
                        icon: const Icon(Icons.hide_image_outlined),
                        label: Text('${l10n.adminRemovePhoto} ${index + 1}'),
                      ),
                  ],
                ),
            ],
            AppSpace.gapXs,
            Text(
              '${l10n.adminReportCount(item.reportCount)}: $reasons',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            for (final note in item.notes)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('“$note”', style: theme.textTheme.bodySmall),
              ),
            if (open)
              OverflowBar(
                alignment: MainAxisAlignment.end,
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
