import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/widgets/chat_photo_widgets.dart';
import 'package:ecommerce_frontend/features/chat/presentation/widgets/quick_reply_picker.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/content_report_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/review_photo_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/content_report_widgets.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_staff_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// One conversation (`/chats/:id`), seen by the customer or, with [seller],
/// by the shop. Replies, blocks and removals arrive live: [ChatThread]
/// follows the conversation's event stream while the screen is open.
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
  static const _maxLength = 1000;
  final _composer = TextEditingController();

  @override
  void dispose() {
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

  /// Picks a photo, shows it and sends it with what is already written.
  Future<void> _sendPhoto() async {
    final context = this.context;
    final picked = await ref.read(reviewPhotoPickerProvider).pick(context);
    if (picked == null || !context.mounted) return;
    final body = _composer.text.trim();
    if (!await ChatPhotoPreview.confirm(context, picked.bytes, body)) return;
    if (!context.mounted) return;
    final sent = await ref
        .read(chatThreadProvider(widget.conversationId).notifier)
        .sendPhoto(picked.bytes, picked.name, body);
    if (sent && context.mounted) _composer.clear();
  }

  /// Puts a saved answer into the message, after what is already written, so
  /// the seller can still change it before sending.
  Future<void> _insertQuickReply() async {
    final context = this.context;
    final reply = await QuickReplyPicker.pick(context);
    if (reply == null || !context.mounted) return;
    final written = _composer.text.trimRight();
    final joined = written.isEmpty ? reply : '$written $reply';
    final text = joined.characters.take(_maxLength).string;
    _composer.value = TextEditingValue(
      text: text,
      selection: .collapsed(offset: text.length),
    );
  }

  /// Reports the other side's message to the admins.
  Future<void> _report(String messageId) async {
    final context = this.context;
    final draft = await ContentReportDialog.show(context, .chatMessage);
    if (draft == null || !context.mounted) return;
    await ref.read(contentReportMutationProvider.notifier).report(.chatMessage, messageId, draft);
  }

  /// Confirms, then blocks the chat for both sides.
  Future<void> _block() async {
    final context = this.context;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'confirm-chat-block'),
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.chatBlockConfirmTitle),
        content: Text(l10n.chatBlockConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: AppWidgetKeys.chatBlockConfirmButton,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.chatBlock),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await _setBlocked(blocked: true);
  }

  /// The banner that replaces the composer is the feedback: a message here
  /// would cover its Unblock button.
  Future<void> _setBlocked({required bool blocked}) =>
      ref.read(chatThreadProvider(widget.conversationId).notifier).setBlocked(blocked: blocked);

  @override
  Widget build(BuildContext context) {
    // Only the participants themselves can report a message.
    final asStaff =
        widget.seller &&
        ref.watch(myShopWorkProvider.select((work) => work.value?.membership != null));
    final l10n = context.l10n;
    final provider = chatThreadProvider(widget.conversationId);
    final thread = ref.watch(provider);
    final mySide = widget.seller ? ChatSide.seller : ChatSide.customer;
    ref.listen(provider.select((value) => value.value?.sendErrorSerial ?? 0), (previous, next) {
      if (next <= (previous ?? 0)) return;
      final error = ref.read(provider).value?.sendError;
      if (error != null) ref.read(appMessengerProvider).show(context, friendlyError(error, l10n));
    });
    ref.listen(contentReportMutationProvider, (previous, next) {
      final messenger = ref.read(appMessengerProvider);
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        messenger.show(context, contentReportError(l10n, next.error));
      }
      if (next.sentSerial != (previous?.sentSerial ?? 0)) messenger.show(context, l10n.reportSent);
    });
    final sending = thread.value?.sending ?? false;
    final blockedBy = thread.value?.blockedBy;
    final blockChanging = thread.value?.blockChanging ?? false;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(widget.title.isEmpty ? l10n.chatsTitle : widget.title),
        actions: [
          // Anyone can block an open chat; only the side that blocked it
          // can lift the block.
          if (thread.hasValue && (blockedBy == null || blockedBy == mySide))
            PopupMenuButton<bool>(
              key: AppWidgetKeys.chatMenuButton,
              tooltip: l10n.chatMenu,
              enabled: !blockChanging,
              onSelected: (block) => block ? _block() : _setBlocked(blocked: false),
              itemBuilder: (_) => [
                if (blockedBy == null)
                  PopupMenuItem(
                    key: AppWidgetKeys.chatBlockMenuItem,
                    value: true,
                    child: Text(l10n.chatBlock),
                  )
                else
                  PopupMenuItem(
                    key: AppWidgetKeys.chatUnblockMenuItem,
                    value: false,
                    child: Text(l10n.chatUnblock),
                  ),
              ],
            ),
        ],
      ),
      body: ResponsiveCenter(
        child: Column(
          children: [
            Expanded(
              child: thread.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => AppErrorState(
                  message: friendlyError(error, l10n),
                  onRetry: () => ref.invalidate(provider),
                ),
                data: (state) {
                  if (state.messages.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpace.lg),
                        child: Text(l10n.chatThreadEmpty, textAlign: .center),
                      ),
                    );
                  }
                  final messages = state.messages;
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
                      final message = messages[messages.length - 1 - index];
                      final mine = message.senderSide == mySide;
                      return ChatBubble(
                        key: AppWidgetKeys.chatBubble(message.id),
                        body: message.body,
                        mine: mine,
                        sentAt: message.createdAt,
                        productId: message.productId,
                        photoUrl: message.photoUrl,
                        photoThumbnailUrl: message.photoThumbnailUrl,
                        automatic: message.automatic,
                        removed: message.removed,
                        onReport: mine || message.removed || asStaff
                            ? null
                            : () => _report(message.id),
                      );
                    },
                  );
                },
              ),
            ),
            if (blockedBy != null)
              ChatBlockedBanner(
                blockedByMe: blockedBy == mySide,
                busy: blockChanging,
                onUnblock: () => _setBlocked(blocked: false),
              )
            else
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
                    crossAxisAlignment: .end,
                    children: [
                      if (widget.seller)
                        IconButton(
                          key: AppWidgetKeys.chatQuickReplies,
                          tooltip: l10n.quickRepliesTitle,
                          onPressed: _insertQuickReply,
                          icon: const Icon(Icons.quickreply_outlined),
                        ),
                      IconButton(
                        key: AppWidgetKeys.chatPhotoButton,
                        tooltip: l10n.chatSendPhoto,
                        onPressed: sending || thread.value == null ? null : _sendPhoto,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                      ),
                      Expanded(
                        child: TextField(
                          key: AppWidgetKeys.chatComposerField,
                          controller: _composer,
                          minLines: 1,
                          maxLines: 5,
                          maxLength: _maxLength,
                          textCapitalization: .sentences,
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
    this.photoUrl,
    this.photoThumbnailUrl,
    this.automatic = false,
    this.removed = false,
    this.onReport,
  });

  final String body;
  final bool mine;
  final DateTime? sentAt;

  /// A product the customer wrote about, shown as a link.
  final String? productId;

  /// The message's photo; tapping the thumbnail opens it.
  final String? photoUrl;
  final String? photoThumbnailUrl;

  /// The shop answered by itself while nobody was there.
  final bool automatic;

  /// An admin removed the message; a placeholder replaces its text.
  final bool removed;

  /// Reports the message; set for the other side's messages. A long press
  /// opens it, and screen readers announce it as the long-press action.
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final productId = this.productId;
    final photoUrl = this.photoUrl;
    final sentAt = this.sentAt;
    final onReport = this.onReport;
    final bubble = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpace.xs),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.sm),
        decoration: BoxDecoration(
          color: mine ? colors.primaryContainer : colors.surfaceContainerHighest,
          borderRadius: AppRadius.brLg,
        ),
        child: Column(
          crossAxisAlignment: mine ? .end : .start,
          children: [
            if (productId != null)
              ActionChip(
                avatar: const Icon(Icons.shopping_bag_outlined, size: AppIconSize.sm),
                label: Text(context.l10n.chatAboutProduct),
                onPressed: () => ProductDetailRoute(id: productId).push<void>(context),
              ),
            if (photoUrl != null && !removed)
              ChatPhotoThumbnail(photoUrl: photoUrl, thumbnailUrl: photoThumbnailUrl ?? photoUrl),
            if (removed)
              Text(
                l10n.chatMessageRemoved,
                style: text.bodyMedium?.copyWith(
                  fontStyle: .italic,
                  color: colors.onSurfaceVariant,
                ),
              )
            else if (body.isNotEmpty)
              Text(
                body,
                style: text.bodyMedium?.copyWith(
                  color: mine ? colors.onPrimaryContainer : colors.onSurface,
                ),
              ),
            if (automatic)
              Text(
                l10n.chatAutomatic,
                style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            if (sentAt != null) ...[
              const SizedBox(height: 2),
              Text(
                sentAt.shortDateTime24(Localizations.localeOf(context).toLanguageTag()),
                style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: onReport == null
          ? bubble
          : Semantics(
              onLongPressHint: l10n.chatReportMessage,
              child: GestureDetector(onLongPress: onReport, child: bubble),
            ),
    );
  }
}

/// Replaces the composer while a chat is blocked: who blocked it and, for
/// the side that did, the way to unblock.
@visibleForTesting
class ChatBlockedBanner extends StatelessWidget {
  const ChatBlockedBanner({
    super.key,
    required this.blockedByMe,
    required this.busy,
    required this.onUnblock,
  });

  final bool blockedByMe;
  final bool busy;
  final VoidCallback onUnblock;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Container(
        key: AppWidgetKeys.chatBlockedBanner,
        width: .infinity,
        margin: const EdgeInsets.all(AppSpace.md),
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: AppRadius.brLg,
        ),
        child: Wrap(
          alignment: .spaceBetween,
          crossAxisAlignment: .center,
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            Text(blockedByMe ? l10n.chatBlockedByYou : l10n.chatBlockedByOther),
            if (blockedByMe)
              OutlinedButton(
                key: AppWidgetKeys.chatUnblockButton,
                onPressed: busy ? null : onUnblock,
                child: Text(l10n.chatUnblock),
              ),
          ],
        ),
      ),
    );
  }
}
