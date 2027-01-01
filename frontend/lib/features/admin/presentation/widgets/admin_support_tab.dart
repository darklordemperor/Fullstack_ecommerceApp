import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/text_extensions.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_moderation_filters.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_moderation_widgets.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_photo_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The support queue: filter by status, read the thread, reply, and set
/// status and priority.
class AdminSupportTab extends ConsumerWidget {
  const AdminSupportTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tickets = ref.watch(adminSupportTicketsProvider);
    final filter = ref.watch(adminTicketStatusFilterProvider);
    final runningId = ref.watch(adminModerationProvider.select((state) => state.runningId));
    final header = AdminFilterChips(
      options: AdminTicketFilter.values,
      keyPrefix: 'admin-ticket-filter',
      labels: [
        for (final option in AdminTicketFilter.values)
          option == .all
              ? l10n.adminFilterAll
              : AdminModerationLabels.ticketStatus(l10n, option.apiValue),
      ],
      selected: filter,
      onSelected: (option) => ref.read(adminTicketStatusFilterProvider.notifier).select(option),
    );
    return tickets.when(
      loading: () => const AppSkeletonList(),
      error: (error, _) => AppErrorState(
        message: friendlyError(error, l10n),
        onRetry: () => ref.invalidate(adminSupportTicketsProvider),
      ),
      data: (page) => AdminModerationList(
        header: header,
        emptyTitle: l10n.noAdminSupportTickets,
        onRefresh: () => ref.refresh(adminSupportTicketsProvider.future),
        footer: AppLoadMoreFooter(
          hasMore: page.hasMore,
          loading: page.loadingMore,
          failed: page.loadMoreFailed,
          onLoadMore: () => ref.read(adminSupportTicketsProvider.notifier).loadMore(),
        ),
        children: [
          for (final ticket in page.items)
            AdminTicketCard(
              key: AppWidgetKeys.adminTicketCard(ticket.id),
              ticketId: ticket.id,
              subject: ticket.subject,
              category: ticket.category,
              status: ticket.status,
              priority: ticket.priority,
              messages: [
                for (final message in ticket.messages)
                  (message.authorRole, message.body, message.photo),
              ],
              busy: runningId != null,
              onReply: (text) =>
                  ref.read(adminModerationProvider.notifier).replyTicket(ticket.id, text),
              onSave: (status, priority) => ref
                  .read(adminModerationProvider.notifier)
                  .updateTicket(ticket.id, status: status, priority: priority),
            ),
        ],
      ),
    );
  }
}

class AdminTicketCard extends StatefulWidget {
  const AdminTicketCard({
    required this.ticketId,
    required this.subject,
    required this.category,
    required this.status,
    required this.priority,
    required this.messages,
    required this.busy,
    required this.onReply,
    required this.onSave,
    super.key,
  });

  final String ticketId;
  final String subject;
  final String category;
  final String status;
  final String priority;

  /// The thread as (author role, body, photo), oldest first.
  final List<(String, String, ReviewPhotoModel?)> messages;
  final bool busy;
  final Future<void> Function(String reply) onReply;
  final Future<void> Function(String status, String priority) onSave;

  @override
  State<AdminTicketCard> createState() => _AdminTicketCardState();
}

class _AdminTicketCardState extends State<AdminTicketCard> {
  final reply = TextEditingController();
  late String status = widget.status;
  late String priority = widget.priority;
  String? replyError;

  @override
  void didUpdateWidget(covariant AdminTicketCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) status = widget.status;
    if (oldWidget.priority != widget.priority) priority = widget.priority;
  }

  @override
  void dispose() {
    reply.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final context = this.context;
    if (reply.text.trim().isEmpty) {
      setState(() => replyError = context.l10n.adminReplyRequired);
      return;
    }
    setState(() => replyError = null);
    await widget.onReply(reply.text);
    if (!context.mounted) return;
    reply.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final statuses = AdminTicketValues.statuses.contains(status)
        ? AdminTicketValues.statuses
        : [status, ...AdminTicketValues.statuses];
    final priorities = AdminTicketValues.priorities.contains(priority)
        ? AdminTicketValues.priorities
        : [priority, ...AdminTicketValues.priorities];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Text(widget.subject, style: theme.textTheme.titleSmall?.copyWith(fontWeight: .w800)),
            Text(
              [
                widget.category,
                AdminModerationLabels.ticketStatus(l10n, widget.status),
                AdminModerationLabels.ticketPriority(l10n, widget.priority),
              ].joinFilled(' · '),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            AppSpace.gapSm,
            for (final (role, body, photo) in widget.messages) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.xs),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text:
                            '${role == 'admin' ? l10n.supportAuthorSupport : l10n.supportAuthorCustomer}: ',
                        style: const TextStyle(fontWeight: .w800),
                      ),
                      TextSpan(text: body),
                    ],
                  ),
                ),
              ),
              if (photo != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.xs),
                  child: ReviewPhotoStrip(
                    photoUrls: [photo.url],
                    thumbnailUrls: [photo.thumbnailUrl],
                  ),
                ),
            ],
            AppSpace.gapSm,
            TextField(
              key: AppWidgetKeys.adminTicketReply(widget.ticketId),
              controller: reply,
              minLines: 1,
              maxLines: 4,
              maxLength: 2000,
              decoration: InputDecoration(labelText: l10n.adminReplyHint, errorText: replyError),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.tonalIcon(
                key: AppWidgetKeys.adminTicketSend(widget.ticketId),
                onPressed: widget.busy ? null : send,
                icon: const Icon(Icons.send_rounded),
                label: Text(l10n.adminSendReply),
              ),
            ),
            AppSpace.gapSm,
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              crossAxisAlignment: .center,
              children: [
                DropdownButton<String>(
                  key: AppWidgetKeys.adminTicketStatus(widget.ticketId),
                  value: status,
                  hint: Text(l10n.ticketStatusLabel),
                  items: [
                    for (final option in statuses)
                      DropdownMenuItem(
                        value: option,
                        child: Text(AdminModerationLabels.ticketStatus(l10n, option)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value case final picked?) setState(() => status = picked);
                  },
                ),
                DropdownButton<String>(
                  key: AppWidgetKeys.adminTicketPriority(widget.ticketId),
                  value: priority,
                  hint: Text(l10n.ticketPriorityLabel),
                  items: [
                    for (final option in priorities)
                      DropdownMenuItem(
                        value: option,
                        child: Text(AdminModerationLabels.ticketPriority(l10n, option)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value case final picked?) setState(() => priority = picked);
                  },
                ),
                OutlinedButton(
                  key: AppWidgetKeys.adminTicketSave(widget.ticketId),
                  onPressed: widget.busy || (status == widget.status && priority == widget.priority)
                      ? null
                      : () => widget.onSave(status, priority),
                  child: Text(l10n.adminSaveTicket),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
