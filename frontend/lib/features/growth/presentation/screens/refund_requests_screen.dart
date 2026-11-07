import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class RefundRequestsScreen extends ConsumerWidget {
  const RefundRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(refundRequestsProvider);
    final money = NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F');
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(tr(ref, 'Refund requests', 'คำขอคืนเงิน')),
      ),
      body: ResponsiveCenter(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(refundRequestsProvider.future),
          child: requests.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => AppErrorState(
              message: friendlyError(error),
              onRetry: () => ref.invalidate(refundRequestsProvider),
            ),
            data: (items) {
              if (items.isEmpty) {
                return ListView(
                  children: [
                    SizedBox(height: MediaQuery.sizeOf(context).height * .18),
                    AppEmptyState(
                      icon: Icons.currency_exchange_rounded,
                      title: tr(ref, 'No refund requests', 'ยังไม่มีคำขอคืนเงิน'),
                      message: tr(
                        ref,
                        'Eligible delivered orders can be requested from order details.',
                        'ขอคืนเงินสำหรับคำสั่งซื้อที่จัดส่งแล้วได้จากหน้ารายละเอียด',
                      ),
                    ),
                  ],
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, index) {
                  final request = items[index];
                  final statusTitle = switch (request.status) {
                    'approved_pending_provider' =>
                      tr(ref, 'Refund processing', 'กำลังดำเนินการคืนเงิน'),
                    'completed' => tr(ref, 'Refund completed', 'คืนเงินสำเร็จ'),
                    'provider_failed' => tr(ref, 'Refund needs attention', 'การคืนเงินต้องตรวจสอบ'),
                    'rejected' => tr(ref, 'Request rejected', 'คำขอถูกปฏิเสธ'),
                    'manual_review' => tr(ref, 'Under manual review', 'กำลังตรวจสอบ'),
                    _ => tr(ref, 'Request received', 'ได้รับคำขอแล้ว'),
                  };
                  final statusColor = switch (request.status) {
                    'completed' => Colors.green,
                    'provider_failed' || 'rejected' => Colors.red,
                    'approved_pending_provider' => Colors.blue,
                    _ => Colors.orange,
                  };
                  final statusMessage = switch (request.status) {
                    'approved_pending_provider' => tr(
                        ref,
                        'The payment provider is processing your refund. This page refreshes automatically.',
                        'ผู้ให้บริการชำระเงินกำลังดำเนินการ หน้านี้จะอัปเดตอัตโนมัติ',
                      ),
                    'completed' => tr(
                        ref,
                        'The provider confirmed your refund.',
                        'ผู้ให้บริการยืนยันการคืนเงินแล้ว',
                      ),
                    'provider_failed' => tr(
                        ref,
                        'The provider could not complete this refund. Support can review it without charging you again.',
                        'ผู้ให้บริการไม่สามารถคืนเงินได้ ฝ่ายช่วยเหลือจะตรวจสอบโดยไม่ทำรายการซ้ำ',
                      ),
                    'rejected' => request.resolution.isEmpty
                        ? tr(
                            ref,
                            'The request did not meet the refund policy.',
                            'คำขอไม่เป็นไปตามนโยบาย',
                          )
                        : request.resolution,
                    _ => tr(
                        ref,
                        'We will notify you when the review status changes.',
                        'เราจะแจ้งเตือนเมื่อสถานะการตรวจสอบเปลี่ยนแปลง',
                      ),
                  };
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                backgroundColor: statusColor.withValues(alpha: .12),
                                foregroundColor: statusColor,
                                child: const Icon(Icons.currency_exchange_rounded),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Order ${request.orderId}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w900),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      money.format(request.amountSatang / 100),
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.w900,
                                          ),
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
                          Text(
                            request.reason,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (request.isProcessing) ...[
                            const SizedBox(height: 14),
                            const LinearProgressIndicator(),
                            if (request.nextReconcileAt case final next?) ...[
                              const SizedBox(height: 8),
                              Text(
                                '${tr(ref, 'Next status check', 'ตรวจสอบสถานะครั้งถัดไป')}: '
                                '${DateFormat.yMMMd(moneyLocale(ref)).add_jm().format(next.toLocal())}',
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
