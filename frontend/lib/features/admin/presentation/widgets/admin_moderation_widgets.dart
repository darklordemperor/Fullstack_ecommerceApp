import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/content_report_widgets.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Chips that narrow an admin queue; the server filters before paging.
class AdminFilterChips<T> extends StatelessWidget {
  const AdminFilterChips({
    required this.options,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.keyPrefix = 'admin-filter',
    super.key,
  });

  /// The filter values, in the same order as [labels].
  final List<T> options;
  final List<String> labels;
  final T selected;
  final ValueChanged<T> onSelected;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.sm,
        children: [
          for (final (index, option) in options.indexed)
            ChoiceChip(
              key: AppWidgetKeys.adminFilter(keyPrefix, index),
              label: Text(labels[index]),
              selected: option == selected,
              onSelected: (_) => onSelected(option),
            ),
        ],
      ),
    );
  }
}

/// The list body every moderation tab shares: pull to refresh, an empty
/// state under the filter, and the load-more footer.
class AdminModerationList extends StatelessWidget {
  const AdminModerationList({
    required this.header,
    required this.children,
    required this.emptyTitle,
    required this.footer,
    required this.onRefresh,
    super.key,
  });

  final Widget header;
  final List<Widget> children;
  final String emptyTitle;
  final Widget footer;
  final AsyncCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            sliver: SliverList.list(
              children: [
                header,
                if (children.isEmpty)
                  SizedBox(
                    height: 320,
                    child: AppEmptyState(
                      icon: Icons.inbox_outlined,
                      title: emptyTitle,
                      message: context.l10n.tryAnotherSearchOrPullDown,
                    ),
                  ),
                ...children,
                footer,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Confirms removing a review, review photo or question and picks the
/// reason its author is told. Pops the reason, or null when kept.
class AdminRemovalDialog extends StatefulWidget {
  const AdminRemovalDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.initialReason,
    super.key,
  });

  final String title;
  final String message;
  final String confirmLabel;

  /// The API value of the reason selected at first.
  final String initialReason;

  static Future<ContentReportReason?> show(
    BuildContext context, {
    required String routeName,
    required String title,
    required String message,
    required String confirmLabel,
    String initialReason = 'other',
  }) => showDialog<ContentReportReason>(
    context: context,
    routeSettings: RouteSettings(name: routeName),
    builder: (_) => AdminRemovalDialog(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      initialReason: initialReason,
    ),
  );

  @override
  State<AdminRemovalDialog> createState() => _AdminRemovalDialogState();
}

class _AdminRemovalDialogState extends State<AdminRemovalDialog> {
  late String reason = widget.initialReason;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            Text(widget.message),
            const SizedBox(height: AppSpace.sm),
            Text(l10n.adminRemoveReasonLabel, style: Theme.of(context).textTheme.labelLarge),
            ContentReportReasonPicker(
              selected: reason,
              onChanged: (value) => setState(() => reason = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.adminKeepIt)),
        FilledButton(
          key: AppWidgetKeys.adminRemovalConfirm,
          style: context.visuals.dangerButtonStyle,
          onPressed: () => Navigator.pop(context, ContentReportReason.fromApi(reason)),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Yes/no confirmation for a moderation action.
abstract final class AdminConfirmDialog {
  static Future<bool> show(
    BuildContext context, {
    required String routeName,
    required String title,
    required String message,
    required String confirmLabel,
    bool destructive = true,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      routeSettings: RouteSettings(name: routeName),
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.l10n.adminKeepIt),
          ),
          FilledButton(
            style: destructive ? dialogContext.visuals.dangerButtonStyle : null,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }
}

/// Labels for the API's ticket and refund values.
abstract final class AdminModerationLabels {
  static String ticketStatus(AppLocalizations l10n, String status) => switch (status) {
    'open' => l10n.ticketStatusOpen,
    'in_progress' => l10n.ticketStatusInProgress,
    'resolved' => l10n.ticketStatusResolved,
    'closed' => l10n.ticketStatusClosed,
    _ => status,
  };

  static String ticketPriority(AppLocalizations l10n, String priority) => switch (priority) {
    'low' => l10n.ticketPriorityLow,
    'normal' => l10n.ticketPriorityNormal,
    'high' => l10n.ticketPriorityHigh,
    'urgent' => l10n.ticketPriorityUrgent,
    _ => priority,
  };

  static String refundStatus(AppLocalizations l10n, String status) => switch (status) {
    'approved_pending_provider' => l10n.refundProcessing,
    'completed' => l10n.refundCompleted,
    'provider_failed' => l10n.refundNeedsAttention,
    'rejected' => l10n.requestRejected,
    'manual_review' => l10n.underManualReview,
    _ => l10n.requestReceived,
  };
}
