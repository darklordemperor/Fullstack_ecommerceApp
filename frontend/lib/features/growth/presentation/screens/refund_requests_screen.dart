import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class RefundRequestsScreen extends ConsumerWidget {
  const RefundRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(moneyLocaleProvider);
    final requests = ref.watch(refundRequestsProvider);
    final money = NumberFormat.currency(locale: locale, symbol: '\u0E3F');
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(context.l10n.refundRequests)),
      body: ResponsiveCenter(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(refundRequestsProvider.future),
          child: requests.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => AppErrorState(
              message: friendlyError(error, context.l10n),
              onRetry: () => ref.invalidate(refundRequestsProvider),
            ),
            data: (page) {
              final items = page.items;
              final footer = AppLoadMoreFooter(
                hasMore: page.hasMore,
                loading: page.loadingMore,
                failed: page.loadMoreFailed,
                onLoadMore: () => ref.read(refundRequestsProvider.notifier).loadMore(),
              );
              if (items.isEmpty) {
                return ListView(
                  children: [
                    SizedBox(height: MediaQuery.sizeOf(context).height * .18),
                    AppEmptyState(
                      icon: Icons.currency_exchange_rounded,
                      title: context.l10n.noRefundRequests,
                      message: context.l10n.eligibleDeliveredOrdersCanBeRequested,
                    ),
                  ],
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, index) {
                  if (index == items.length) return footer;
                  final request = items[index];
                  final statusTitle = switch (request.status) {
                    'approved_pending_provider' => context.l10n.refundProcessing,
                    'completed' => context.l10n.refundCompleted,
                    'provider_failed' => context.l10n.refundNeedsAttention,
                    'rejected' => context.l10n.requestRejected,
                    'manual_review' => context.l10n.underManualReview,
                    _ => context.l10n.requestReceived,
                  };
                  final statusColor = switch (request.status) {
                    'completed' => Colors.green,
                    'provider_failed' || 'rejected' => Colors.red,
                    'approved_pending_provider' => Colors.blue,
                    _ => Colors.orange,
                  };
                  final statusMessage = switch (request.status) {
                    'approved_pending_provider' => context.l10n.thePaymentProviderIsProcessingYour,
                    'completed' => context.l10n.theProviderConfirmedYourRefund,
                    'provider_failed' => context.l10n.theProviderCouldNotCompleteThis,
                    'rejected' =>
                      request.resolution.isEmpty
                          ? context.l10n.theRequestDidNotMeetThe
                          : request.resolution,
                    _ => context.l10n.weWillNotifyYouWhenThe,
                  };
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: .start,
                        children: [
                          Row(
                            crossAxisAlignment: .start,
                            children: [
                              CircleAvatar(
                                backgroundColor: statusColor.withValues(alpha: .12),
                                foregroundColor: statusColor,
                                child: const Icon(Icons.currency_exchange_rounded),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: .start,
                                  children: [
                                    Text(
                                      context.l10n.refundOrderTitle(request.orderId),
                                      maxLines: 1,
                                      overflow: .ellipsis,
                                      style: const TextStyle(fontWeight: .w900),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      money.format(request.amountSatang / 100),
                                      style: Theme.of(context).textTheme.titleMedium
                                          ?.copyWith(fontWeight: .w900),
                                    ),
                                  ],
                                ),
                              ),
                              Chip(
                                side: BorderSide(color: statusColor.withValues(alpha: .3)),
                                backgroundColor: statusColor.withValues(alpha: .08),
                                label: Text(statusTitle),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(statusMessage),
                          const SizedBox(height: 8),
                          Text(request.reason, style: Theme.of(context).textTheme.bodySmall),
                          if (request.isProcessing) ...[
                            const SizedBox(height: 14),
                            const LinearProgressIndicator(),
                            if (request.nextReconcileAt case final next?) ...[
                              const SizedBox(height: 8),
                              Text(
                                context.l10n.nextStatusCheckAt(
                                  DateFormat.yMMMd(locale).add_jm().format(next.toLocal()),
                                ),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
