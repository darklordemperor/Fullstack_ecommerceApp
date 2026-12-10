import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// How often an open chat checks for new messages; the app has no live
/// connection, so this is the delay before a reply shows up.
const chatPollInterval = Duration(seconds: 5);

/// One conversation (`/chats/:id`), seen by the customer or, with [seller],
/// by the shop.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    super.key,
    required this.conversationId,
    required this.title,
    this.seller = false,
  });

  final String conversationId;

  /// The other party's name for the app bar.
  final String title;
  final bool seller;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _composer = TextEditingController();
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(chatPollInterval, (_) {
      unawaited(ref.read(chatThreadProvider(widget.conversationId).notifier).poll());
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _composer.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final context = this.context;
    final body = _composer.text.trim();
    if (body.isEmpty) return;
    final sent = await ref.read(chatThreadProvider(widget.conversationId).notifier).send(body);
    if (sent && context.mounted) _composer.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = chatThreadProvider(widget.conversationId);
    final thread = ref.watch(provider);
    final mySide = widget.seller ? ChatSide.seller : ChatSide.customer;
    ref.listen(provider.select((value) => value.value?.sendErrorSerial ?? 0), (previous, next) {
      if (next <= (previous ?? 0)) return;
      final error = ref.read(provider).value?.sendError;
      if (error != null) ref.read(appMessengerProvider).show(context, friendlyError(error));
    });
    final sending = thread.value?.sending ?? false;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(widget.title.isEmpty ? l10n.chatsTitle : widget.title),
      ),
      body: ResponsiveCenter(
        child: Column(
          children: [
            Expanded(
              child: thread.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorState(
                  message: friendlyError(error),
                  onRetry: () => ref.invalidate(provider),
                ),
                data: (state) {
                  if (state.messages.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpace.lg),
                        child: Text(l10n.chatThreadEmpty, textAlign: TextAlign.center),
                      ),
                    );
                  }
                  final messages = state.messages.reversed.toList(growable: false);
                  final olderRow = state.hasBefore ? 1 : 0;
                  // Reversed, so the newest message sits at the bottom and
                  // the list opens scrolled to it.
                  return ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(AppSpace.md),
                    itemCount: messages.length + olderRow,
                    itemBuilder: (context, index) {
                      if (index == messages.length) {
                        return Center(
                          child: TextButton(
                            onPressed: state.loadingOlder
                                ? null
                                : () => ref.read(provider.notifier).loadOlder(),
                            child: Text(l10n.chatLoadEarlier),
                          ),
                        );
                      }
                      final message = messages[index];
                      return ChatBubble(
                        body: message.body,
                        mine: message.senderSide == mySide,
                        sentAt: message.createdAt,
                        productId: message.productId,
                      );
                    },
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.md,
                  AppSpace.sm,
                  AppSpace.sm,
                  AppSpace.md,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        key: AppWidgetKeys.chatComposerField,
                        controller: _composer,
                        minLines: 1,
                        maxLines: 5,
                        maxLength: 1000,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: l10n.chatMessageLabel,
                          hintText: l10n.chatMessageHint,
                          counterText: '',
                        ),
                      ),
                    ),
                    AppSpace.gapSm,
                    IconButton.filled(
                      key: AppWidgetKeys.chatSendButton,
                      tooltip: l10n.chatSend,
                      onPressed: sending || thread.value == null ? null : _send,
                      icon: sending
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One message: the user's own on the right, the other party's on the left.
@visibleForTesting
class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required this.body,
    required this.mine,
    required this.sentAt,
    required this.productId,
  });

  final String body;
  final bool mine;
  final DateTime? sentAt;

  /// A product the customer wrote about, shown as a link.
  final String? productId;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final productId = this.productId;
    final sentAt = this.sentAt;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: AppSpace.xs),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.sm),
          decoration: BoxDecoration(
            color: mine ? colors.primaryContainer : colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (productId != null)
                ActionChip(
                  avatar: const Icon(Icons.shopping_bag_outlined, size: AppIconSize.sm),
                  label: Text(context.l10n.chatAboutProduct),
                  onPressed: () => ProductDetailRoute(id: productId).push<void>(context),
                ),
              Text(
                body,
                style: text.bodyMedium?.copyWith(
                  color: mine ? colors.onPrimaryContainer : colors.onSurface,
                ),
              ),
              if (sentAt != null) ...[
                const SizedBox(height: 2),
                Text(
                  DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag())
                      .add_Hm()
                      .format(sentAt),
                  style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
