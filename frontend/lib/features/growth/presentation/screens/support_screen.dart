import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tickets = ref.watch(supportTicketsProvider);
    final submitting = ref.watch(
      growthMutationProvider.select(
        (state) => state.isRunning(GrowthOperation.support),
      ),
    );
    ref.listen(
      growthMutationProvider.select(
        (state) => state.errorSerialFor(GrowthOperation.support),
      ),
      (previous, next) {
        if (next <= (previous ?? 0)) return;
        final error = ref.read(growthMutationProvider).errorFor(GrowthOperation.support);
        ref
            .read(appMessengerProvider)
            .show(context, friendlyError(error ?? StateError('Action failed')));
      },
    );
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.customerSupport),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: submitting ? null : () => _createTicket(context, ref),
        icon: const Icon(Icons.add_comment_outlined),
        label: Text(context.l10n.newTicket),
      ),
      body: ResponsiveCenter(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(supportTicketsProvider.future),
          child: tickets.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => AppErrorState(
              message: friendlyError(error),
              onRetry: () => ref.invalidate(supportTicketsProvider),
            ),
            data: (page) {
              final items = page.items;
              final footer = AppLoadMoreFooter(
                hasMore: page.hasMore,
                loading: page.loadingMore,
                failed: page.loadMoreFailed,
                onLoadMore: () => ref.read(supportTicketsProvider.notifier).loadMore(),
              );
              if (items.isEmpty) {
                return ListView(
                  children: [
                    SizedBox(height: MediaQuery.sizeOf(context).height * .16),
                    AppEmptyState(
                      icon: Icons.support_agent_rounded,
                      title: context.l10n.noSupportTickets,
                      message: context.l10n.createATicketWhenYouNeed,
                    ),
                  ],
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: items.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, index) {
                  if (index == items.length) return footer;
                  final ticket = items[index];
                  return SupportTicketCard(
                    subject: ticket.subject,
                    category: ticket.category,
                    status: ticket.status,
                    messages: [
                      for (final message in ticket.messages)
                        SupportMessageBubble(
                          body: message.body,
                          fromCustomer: message.authorRole == 'customer',
                        ),
                    ],
                    onReply: ticket.status == 'closed' || submitting
                        ? null
                        : () => _reply(context, ref, ticket.id, ticket.subject),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _createTicket(BuildContext context, WidgetRef ref) async {
    final draft = await showDialog<_TicketDraft>(
      context: context,
      routeSettings: const RouteSettings(name: 'create-support-ticket'),
      builder: (_) => const CreateTicketDialog(),
    );
    if (draft == null) return;
    await ref
        .read(growthMutationProvider.notifier)
        .createSupportTicket(draft.subject, draft.category, draft.message);
  }

  Future<void> _reply(BuildContext context, WidgetRef ref, String ticketId, String subject) async {
    final message = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'reply-support-ticket'),
      builder: (_) => SupportReplyDialog(subject: subject),
    );
    if (message == null) return;
    await ref.read(growthMutationProvider.notifier).replySupportTicket(ticketId, message);
  }
}

@visibleForTesting
class SupportTicketCard extends StatelessWidget {
  const SupportTicketCard({
    super.key,
    required this.subject,
    required this.category,
    required this.status,
    required this.messages,
    required this.onReply,
  });

  final String subject;
  final String category;
  final String status;

  /// The conversation, one [SupportMessageBubble] per message.
  final List<Widget> messages;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: .12),
          child: Icon(Icons.support_agent_rounded, color: colors.primary),
        ),
        title: Text(
          subject,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: Text('$category • $status'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          ...messages,
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: onReply,
              icon: const Icon(Icons.reply_rounded),
              label: Text(context.l10n.reply),
            ),
          ),
        ],
      ),
    );
  }
}

/// One support message, on the right when the customer wrote it.
@visibleForTesting
class SupportMessageBubble extends StatelessWidget {
  const SupportMessageBubble({super.key, required this.body, required this.fromCustomer});

  final String body;
  final bool fromCustomer;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: fromCustomer ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: fromCustomer ? colors.primaryContainer : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(body),
      ),
    );
  }
}

class _TicketDraft {
  const _TicketDraft(this.subject, this.category, this.message);

  final String subject;
  final String category;
  final String message;
}

@visibleForTesting
class CreateTicketDialog extends StatefulWidget {
  const CreateTicketDialog({super.key});

  @override
  State<CreateTicketDialog> createState() => _CreateTicketDialogState();
}

class _CreateTicketDialogState extends State<CreateTicketDialog> {
  final formKey = GlobalKey<FormState>();
  final subject = TextEditingController();
  final message = TextEditingController();
  String category = 'order';

  @override
  void dispose() {
    subject.dispose();
    message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.createSupportTicket),
      content: SizedBox(
        width: 480,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: subject,
                  autofocus: true,
                  maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  validator: (value) =>
                      (value?.trim().length ?? 0) < 5 ? 'Use at least 5 characters.' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    DropdownMenuItem(value: 'order', child: Text(context.l10n.supportTopicOrder)),
                    DropdownMenuItem(value: 'payment', child: Text(context.l10n.payment)),
                    DropdownMenuItem(
                      value: 'account',
                      child: Text(context.l10n.supportTopicAccount),
                    ),
                    DropdownMenuItem(value: 'other', child: Text(context.l10n.supportTopicOther)),
                  ],
                  onChanged: (value) => setState(() => category = value ?? 'order'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: message,
                  minLines: 4,
                  maxLines: 7,
                  maxLength: 2000,
                  decoration: const InputDecoration(labelText: 'Message'),
                  validator: (value) =>
                      (value?.trim().length ?? 0) < 10 ? 'Use at least 10 characters.' : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(
              context,
              _TicketDraft(
                subject.text.trim(),
                category,
                message.text.trim(),
              ),
            );
          },
          child: Text(context.l10n.create),
        ),
      ],
    );
  }
}

@visibleForTesting
class SupportReplyDialog extends StatefulWidget {
  const SupportReplyDialog({super.key, required this.subject});

  final String subject;

  @override
  State<SupportReplyDialog> createState() => _SupportReplyDialogState();
}

class _SupportReplyDialogState extends State<SupportReplyDialog> {
  final formKey = GlobalKey<FormState>();
  final message = TextEditingController();

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Reply: ${widget.subject}'),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: message,
          autofocus: true,
          minLines: 3,
          maxLines: 7,
          maxLength: 2000,
          decoration: const InputDecoration(labelText: 'Message'),
          validator: _required,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(context, message.text.trim());
          },
          child: Text(context.l10n.send),
        ),
      ],
    );
  }
}

String? _required(String? value) => value == null || value.trim().isEmpty ? 'Required' : null;
