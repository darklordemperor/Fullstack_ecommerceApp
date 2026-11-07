import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(error ?? StateError('Action failed'))),
          ),
        );
      },
    );
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(tr(ref, 'Customer support', 'ศูนย์ช่วยเหลือ')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: submitting ? null : () => _createTicket(context, ref),
        icon: const Icon(Icons.add_comment_outlined),
        label: Text(tr(ref, 'New ticket', 'สร้างคำร้อง')),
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
            data: (items) {
              if (items.isEmpty) {
                return ListView(
                  children: [
                    SizedBox(height: MediaQuery.sizeOf(context).height * .16),
                    AppEmptyState(
                      icon: Icons.support_agent_rounded,
                      title: tr(
                        ref,
                        'No support tickets',
                        'ยังไม่มีคำร้องช่วยเหลือ',
                      ),
                      message: tr(
                        ref,
                        'Create a ticket when you need help with an order or account.',
                        'สร้างคำร้องเมื่อต้องการความช่วยเหลือเกี่ยวกับคำสั่งซื้อหรือบัญชี',
                      ),
                    ),
                  ],
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, index) => _TicketCard(
                  ticket: items[index],
                  onReply: items[index].status == 'closed' || submitting
                      ? null
                      : () => _reply(context, ref, items[index]),
                ),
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
      builder: (_) => const _CreateTicketDialog(),
    );
    if (draft == null) return;
    await ref
        .read(growthMutationProvider.notifier)
        .createSupportTicket(draft.subject, draft.category, draft.message);
  }

  Future<void> _reply(
    BuildContext context,
    WidgetRef ref,
    SupportTicketModel ticket,
  ) async {
    final message = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'reply-support-ticket'),
      builder: (_) => _ReplyDialog(subject: ticket.subject),
    );
    if (message == null) return;
    await ref.read(growthMutationProvider.notifier).replySupportTicket(ticket.id, message);
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket, required this.onReply});

  final SupportTicketModel ticket;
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
          ticket.subject,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: Text('${ticket.category} • ${ticket.status}'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          for (final message in ticket.messages)
            Align(
              alignment:
                  message.authorRole == 'customer' ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 520),
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: message.authorRole == 'customer'
                      ? colors.primaryContainer
                      : colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(message.body),
              ),
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: onReply,
              icon: const Icon(Icons.reply_rounded),
              label: const Text('Reply'),
            ),
          ),
        ],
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

class _CreateTicketDialog extends StatefulWidget {
  const _CreateTicketDialog();

  @override
  State<_CreateTicketDialog> createState() => _CreateTicketDialogState();
}

class _CreateTicketDialogState extends State<_CreateTicketDialog> {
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
      title: const Text('Create support ticket'),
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
                  items: const [
                    DropdownMenuItem(value: 'order', child: Text('Order')),
                    DropdownMenuItem(value: 'payment', child: Text('Payment')),
                    DropdownMenuItem(value: 'account', child: Text('Account')),
                    DropdownMenuItem(value: 'other', child: Text('Other')),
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
          child: const Text('Cancel'),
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
          child: const Text('Create'),
        ),
      ],
    );
  }
}

class _ReplyDialog extends StatefulWidget {
  const _ReplyDialog({required this.subject});

  final String subject;

  @override
  State<_ReplyDialog> createState() => _ReplyDialogState();
}

class _ReplyDialogState extends State<_ReplyDialog> {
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
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(context, message.text.trim());
          },
          child: const Text('Send'),
        ),
      ],
    );
  }
}

String? _required(String? value) => value == null || value.trim().isEmpty ? 'Required' : null;
