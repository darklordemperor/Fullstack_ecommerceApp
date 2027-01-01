import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/widgets/chat_auto_reply_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The user's chats with shops (`/chats`), or a shop's chats with its
/// customers (`/chats?seller=true`), most recent activity first.
class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key, this.seller = false});

  /// Lists the signed-in seller's shop chats instead of their own.
  final bool seller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final side = seller ? ChatSide.seller : ChatSide.customer;
    final provider = conversationsProvider(side);
    final conversations = ref.watch(provider);
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(seller ? l10n.shopChatsTitle : l10n.chatsTitle),
        actions: [
          if (seller)
            IconButton(
              key: AppWidgetKeys.chatAutoReplyOpen,
              tooltip: l10n.chatAutoReplyTitle,
              icon: const Icon(Icons.nights_stay_outlined),
              onPressed: () => ChatAutoReplySheet.show(context),
            ),
        ],
      ),
      body: ResponsiveCenter(
        child: conversations.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorState(
            message: friendlyError(error, l10n),
            onRetry: () => ref.invalidate(provider),
          ),
          data: (page) {
            if (page.items.isEmpty) {
              return RefreshIndicator(
                onRefresh: () => ref.refresh(provider.future),
                child: ListView(
                  children: [
                    AppEmptyState(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: l10n.chatsEmptyTitle,
                      message: seller ? l10n.shopChatsEmptyBody : l10n.chatsEmptyBody,
                    ),
                  ],
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () => ref.refresh(provider.future),
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSpace.lg),
                itemCount: page.items.length + 1,
                separatorBuilder: (_, _) => AppSpace.gapSm,
                itemBuilder: (context, index) {
                  if (index == page.items.length) {
                    return AppLoadMoreFooter(
                      hasMore: page.hasMore,
                      loading: page.loadingMore,
                      failed: page.loadMoreFailed,
                      onLoadMore: () => ref.read(provider.notifier).loadMore(),
                    );
                  }
                  final conversation = page.items[index];
                  final lastMessage = conversation.lastPhoto && conversation.lastMessage.isEmpty
                      ? l10n.chatPhotoSent
                      : conversation.lastMessage;
                  final preview = conversation.lastSenderSide == side
                      ? l10n.chatYouPrefix(lastMessage)
                      : lastMessage;
                  return ConversationTile(
                    conversationId: conversation.id,
                    name: conversation.counterpartName(side),
                    preview: preview,
                    unread: conversation.unreadFor(side),
                    lastMessageAt: conversation.lastMessageAt,
                    seller: seller,
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

@visibleForTesting
class ConversationTile extends ConsumerWidget {
  const ConversationTile({
    super.key,
    required this.conversationId,
    required this.name,
    required this.preview,
    required this.unread,
    required this.lastMessageAt,
    required this.seller,
  });

  final String conversationId;

  /// The other party: the shop for a customer, the customer for a shop.
  final String name;
  final String preview;
  final int unread;
  final DateTime? lastMessageAt;
  final bool seller;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    await ChatRoute(id: conversationId, title: name, seller: seller).push<void>(context);
    // Opening the chat marked it read on the server.
    if (context.mounted) ref.invalidate(conversationsProvider(seller ? .seller : .customer));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final when = lastMessageAt;
    return Card(
      key: AppWidgetKeys.conversationTile(conversationId),
      child: ListTile(
        onTap: () => unawaited(_open(context, ref)),
        leading: CircleAvatar(child: Text((name.characters.firstOrNull ?? '?').toUpperCase())),
        // The date sits beside the name and the badge beside the preview, so
        // both grow with the text size (a trailing column is capped at 56 px
        // and overflowed at 200% text).
        title: Row(
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: .ellipsis,
                style: TextStyle(fontWeight: unread > 0 ? .w900 : .w700),
              ),
            ),
            if (when != null) ...[
              AppSpace.gapXs,
              Text(
                when.shortDate(Localizations.localeOf(context).toLanguageTag()),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
        subtitle: Row(
          children: [
            Expanded(child: Text(preview, maxLines: 2, overflow: .ellipsis)),
            if (unread > 0) ...[
              AppSpace.gapXs,
              Semantics(
                label: l10n.chatUnreadCount(unread),
                child: ExcludeSemantics(
                  child: Badge(
                    label: Text('$unread'),
                    backgroundColor: colors.primary,
                    textColor: colors.onPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
