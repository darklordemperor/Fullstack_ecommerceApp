import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/quick_reply_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_question_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The shop's saved answers, shown in a bottom sheet by [pick]. A tap closes it
/// with the text, for the caller to put into the message. The seller also adds,
/// edits and deletes them here, so it follows the list while it is open.
class QuickReplyPicker extends ConsumerStatefulWidget {
  const QuickReplyPicker({super.key});

  static Future<String?> pick(BuildContext context) => showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    routeSettings: const RouteSettings(name: 'quick-replies'),
    builder: (_) => const QuickReplyPicker(),
  );

  @override
  ConsumerState<QuickReplyPicker> createState() => _QuickReplyPickerState();
}

class _QuickReplyPickerState extends ConsumerState<QuickReplyPicker> {
  bool _saving = false;

  /// Shown in the sheet, which would cover a message at the screen's bottom.
  Object? _error;

  Future<void> _write([String? old]) async {
    final context = this.context;
    final l10n = context.l10n;
    final text = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'quick-reply-text'),
      builder: (_) => ProductTextEntryDialog(
        title: old == null ? l10n.quickReplyAdd : l10n.quickReplyEdit,
        label: l10n.quickReplyLabel,
        hint: l10n.quickReplyHint,
        minLength: 1,
        maxLength: QuickReplies.maxLength,
        initialText: old ?? '',
        invalidMessage: l10n.quickReplyEmpty,
      ),
    );
    if (text == null || text == old || !context.mounted) return;
    await _run((replies) => old == null ? replies.add(text) : replies.edit(old, text));
  }

  Future<void> _run(Future<Object?> Function(QuickReplies replies) change) async {
    final context = this.context;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await change(ref.read(quickRepliesProvider.notifier));
    if (!context.mounted) return;
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final replies = ref.watch(quickRepliesProvider);
    final colors = Theme.of(context).colorScheme;
    return replies.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorState(
        message: friendlyError(error, l10n),
        onRetry: () => ref.invalidate(quickRepliesProvider),
      ),
      data: (items) => AppSectionedList(
        padding: const EdgeInsets.only(left: AppSpace.md, right: AppSpace.md, bottom: AppSpace.lg),
        leading: [
          Text(
            l10n.quickRepliesTitle,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
          ),
          AppSpace.gapXs,
          Text(
            items.isEmpty ? l10n.quickRepliesEmpty : l10n.quickRepliesHelp,
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          if (_error case final error?) ...[
            AppSpace.gapSm,
            Text(friendlyError(error, l10n), style: TextStyle(color: colors.error)),
          ],
        ],
        itemCount: items.length,
        itemBuilder: (context, index) {
          final reply = items[index];
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(reply),
            onTap: () => Navigator.pop(context, reply),
            trailing: PopupMenuButton<VoidCallback>(
              tooltip: l10n.quickReplyMenu,
              enabled: !_saving,
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(value: () => _write(reply), child: Text(l10n.quickReplyEdit)),
                PopupMenuItem(
                  value: () => _run((replies) => replies.remove(reply)),
                  child: Text(l10n.delete),
                ),
              ],
            ),
          );
        },
        trailing: [
          AppSpace.gapSm,
          OutlinedButton.icon(
            key: AppWidgetKeys.quickReplyAdd,
            onPressed: _saving || items.length >= QuickReplies.maxReplies ? null : _write,
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.quickReplyAdd),
          ),
        ],
      ),
    );
  }
}
