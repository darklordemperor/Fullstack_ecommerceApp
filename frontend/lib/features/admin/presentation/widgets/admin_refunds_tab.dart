import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_moderation_filters.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_moderation_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The refund queue: risk, provider state, approve or reject with a note,
/// and a provider recheck that never refunds twice.
class AdminRefundsTab extends ConsumerWidget {
  const AdminRefundsTab({super.key});

  Future<void> decide(
    BuildContext context,
    WidgetRef ref, {
    required String refundId,
    required String amount,
    required bool approve,
    required String note,
  }) async {
    final l10n = context.l10n;
    final decision = approve ? AdminRefundDecision.approve : AdminRefundDecision.reject;
    final confirmed = await AdminConfirmDialog.show(
      context,
      routeName: approve ? 'confirm-admin-refund-approve' : 'confirm-admin-refund-reject',
      title: approve ? l10n.adminApproveRefundTitle : l10n.adminRejectRefundTitle,
      message: approve ? l10n.adminApproveRefundMessage(amount) : l10n.adminRejectRefundMessage,
      confirmLabel: approve ? l10n.adminApproveRefund : l10n.adminRejectRefund,
      destructive: !approve,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(adminModerationProvider.notifier).resolveRefund(refundId, decision, note);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final refunds = ref.watch(adminRefundsProvider);
    final filter = ref.watch(adminRefundStatusFilterProvider);
    final busy = ref.watch(adminModerationProvider.select((state) => state.isRunning));
    final locale = moneyLocale(ref);
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminFilterChips(
          keyPrefix: 'admin-refund-filter',
          labels: [
            for (final option in AdminRefundFilter.values)
              option == AdminRefundFilter.all
                  ? l10n.adminFilterAll
                  : AdminModerationLabels.refundStatus(l10n, option.apiValue),
          ],
          selected: filter.index,
          onSelected: (index) => ref
              .read(adminRefundStatusFilterProvider.notifier)
              .select(AdminRefundFilter.values[index]),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.sm),
          child: Text(
            l10n.adminRecheckNote,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
    return refunds.when(
      loading: () => const AppSkeletonList(),
      error: (error, _) => AppErrorState(
        message: friendlyError(error),
        onRetry: () => ref.invalidate(adminRefundsProvider),
      ),
      data: (page) => AdminModerationList(
        header: header,
        emptyTitle: l10n.noAdminRefunds,
        onRefresh: () => ref.refresh(adminRefundsProvider.future),
        footer: AppLoadMoreFooter(
          hasMore: page.hasMore,
          loading: page.loadingMore,
          failed: page.loadMoreFailed,
          onLoadMore: () => ref.read(adminRefundsProvider.notifier).loadMore(),
        ),
        children: [
          for (final refund in page.items)
            AdminRefundCard(
              key: ValueKey<String>('admin-refund-${refund.id}'),
              refundId: refund.id,
              orderId: refund.orderId,
              reason: refund.reason,
              status: refund.status,
              amount: (refund.amountSatang / 100).asCurrency(locale),
              riskScore: refund.riskScore,
              riskSignals: refund.riskSignals,
              providerStatus: refund.providerStatus,
              resolution: refund.resolution,
              busy: busy,
              canDecide: refund.status == 'pending' || refund.status == 'manual_review',
              canRecheck: refund.status == 'approved_pending_provider' &&
                  (refund.providerRefundId?.isNotEmpty ?? false),
              onDecide: (decision, note) => decide(
                context,
                ref,
                refundId: refund.id,
                amount: (refund.amountSatang / 100).asCurrency(locale),
                approve: decision == AdminRefundDecision.approve,
                note: note,
              ),
              onRecheck: () => ref.read(adminModerationProvider.notifier).recheckRefund(refund.id),
            ),
        ],
      ),
    );
  }
}

class AdminRefundCard extends StatefulWidget {
  const AdminRefundCard({
    required this.refundId,
    required this.orderId,
    required this.reason,
    required this.status,
    required this.amount,
    required this.riskScore,
    required this.riskSignals,
    required this.providerStatus,
    required this.resolution,
    required this.busy,
    required this.canDecide,
    required this.canRecheck,
    required this.onDecide,
    required this.onRecheck,
    super.key,
  });

  final String refundId;
  final String orderId;
  final String reason;
  final String status;

  /// The refund amount, already formatted.
  final String amount;
  final int riskScore;
  final List<String> riskSignals;
  final String? providerStatus;
  final String resolution;
  final bool busy;
  final bool canDecide;
  final bool canRecheck;
  final Future<void> Function(AdminRefundDecision decision, String note) onDecide;
  final VoidCallback onRecheck;

  @override
  State<AdminRefundCard> createState() => _AdminRefundCardState();
}

class _AdminRefundCardState extends State<AdminRefundCard> {
  final note = TextEditingController();

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final risky = widget.riskScore >= 50;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l10n.adminRefundOrder(widget.orderId),
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  AdminModerationLabels.refundStatus(l10n, widget.status),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            AppSpace.gapXs,
            Text(widget.reason),
            AppSpace.gapXs,
            Text(
              [
                widget.amount,
                l10n.adminRefundRisk(widget.riskScore),
                if (widget.providerStatus case final status? when status.isNotEmpty)
                  l10n.adminRefundProvider(status),
              ].join(' · '),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: risky ? theme.colorScheme.error : null,
              ),
            ),
            if (widget.riskSignals.isNotEmpty) ...[
              AppSpace.gapXs,
              Wrap(
                spacing: AppSpace.xs,
                runSpacing: AppSpace.xs,
                children: [
                  for (final signal in widget.riskSignals)
                    Chip(label: Text(signal), visualDensity: VisualDensity.compact),
                ],
              ),
            ],
            if (widget.resolution.isNotEmpty) ...[
              AppSpace.gapXs,
              Text(
                widget.resolution,
                style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
              ),
            ],
            if (widget.canDecide) ...[
              AppSpace.gapSm,
              TextField(
                key: AppWidgetKeys.adminRefundNote(widget.refundId),
                controller: note,
                maxLength: 500,
                decoration: InputDecoration(labelText: l10n.adminRefundNoteLabel),
              ),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSpace.sm,
                runSpacing: AppSpace.sm,
                children: [
                  OutlinedButton(
                    key: AppWidgetKeys.adminRefundReject(widget.refundId),
                    onPressed: widget.busy
                        ? null
                        : () => widget.onDecide(AdminRefundDecision.reject, note.text),
                    child: Text(l10n.adminRejectRefund),
                  ),
                  FilledButton(
                    key: AppWidgetKeys.adminRefundApprove(widget.refundId),
                    onPressed: widget.busy
                        ? null
                        : () => widget.onDecide(AdminRefundDecision.approve, note.text),
                    child: Text(l10n.adminApproveRefund),
                  ),
                ],
              ),
            ],
            if (widget.canRecheck)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  key: AppWidgetKeys.adminRefundRecheck(widget.refundId),
                  onPressed: widget.busy ? null : widget.onRecheck,
                  icon: const Icon(Icons.sync_rounded),
                  label: Text(l10n.adminRecheckRefund),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
