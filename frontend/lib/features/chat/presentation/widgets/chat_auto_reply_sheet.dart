import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_auto_reply.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_auto_reply_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Where a shop sets what it answers while nobody is there.
class ChatAutoReplySheet extends ConsumerWidget {
  const ChatAutoReplySheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    isScrollControlled: true,
    routeSettings: const RouteSettings(name: 'chat-auto-reply'),
    builder: (_) => const ChatAutoReplySheet(),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(chatAutoReplyProvider);
    return Padding(
      // Keeps the text field above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: saved.when(
        loading: () =>
            const SizedBox(height: 200, child: Center(child: CircularProgressIndicator())),
        error: (error, _) => AppErrorState(
          message: friendlyError(error, context.l10n),
          onRetry: () => ref.invalidate(chatAutoReplyProvider),
        ),
        data: (reply) => ChatAutoReplyForm(initial: reply),
      ),
    );
  }
}

@visibleForTesting
class ChatAutoReplyForm extends ConsumerStatefulWidget {
  const ChatAutoReplyForm({required this.initial, super.key});

  final ChatAutoReplyModel initial;

  @override
  ConsumerState<ChatAutoReplyForm> createState() => _ChatAutoReplyFormState();
}

class _ChatAutoReplyFormState extends ConsumerState<ChatAutoReplyForm> {
  late final _text = TextEditingController(text: widget.initial.text);
  late ChatAutoReplyModel _draft = widget.initial;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool opening}) async {
    final context = this.context;
    final shown = DateTime.parse('2024-01-01 ${opening ? _draft.opens : _draft.closes}');
    final time = await showTimePicker(
      context: context,
      routeSettings: const RouteSettings(name: 'chat-auto-reply-time'),
      initialTime: .fromDateTime(shown),
    );
    if (!context.mounted) return;
    if (time == null) return;
    String two(int value) => value.toString().padLeft(2, '0');
    final text = '${two(time.hour)}:${two(time.minute)}';
    setState(
      () => _draft = opening ? _draft.withHours(opens: text) : _draft.withHours(closes: text),
    );
  }

  Future<void> _save() async {
    final context = this.context;
    final l10n = context.l10n;
    final reply = _draft.withText(_text.text.trim());
    final wrong = switch (reply) {
      ChatAutoReplyModel(enabled: true, text: '') => l10n.chatAutoReplyEmpty,
      // Times written HH:MM sort like the times themselves.
      _ when reply.opens.compareTo(reply.closes) >= 0 => l10n.chatAutoReplyHoursInvalid,
      _ => null,
    };
    setState(() {
      _error = wrong;
      _saving = wrong == null;
    });
    if (wrong != null) return;
    final error = await ref.read(chatAutoReplyProvider.notifier).save(reply);
    if (!context.mounted) return;
    if (error == null) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _saving = false;
      _error = friendlyError(error, l10n);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: AppSpace.lg, right: AppSpace.lg, bottom: AppSpace.lg),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Text(
            l10n.chatAutoReplyTitle,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
          ),
          AppSpace.gapXs,
          Text(l10n.chatAutoReplyHelp),
          SwitchListTile(
            key: AppWidgetKeys.chatAutoReplySwitch,
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.chatAutoReplySwitch),
            value: _draft.enabled,
            onChanged: (enabled) => setState(() => _draft = _draft.switched(on: enabled)),
          ),
          TextField(
            key: AppWidgetKeys.chatAutoReplyText,
            controller: _text,
            minLines: 2,
            maxLines: 5,
            maxLength: ChatAutoReplyModel.maxLength,
            decoration: InputDecoration(
              labelText: l10n.chatAutoReplyText,
              hintText: l10n.chatAutoReplyHint,
              alignLabelWithHint: true,
            ),
          ),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              OutlinedButton(
                key: AppWidgetKeys.chatAutoReplyOpens,
                onPressed: () => _pick(opening: true),
                child: Text(l10n.chatAutoReplyOpens(_draft.opens)),
              ),
              OutlinedButton(
                key: AppWidgetKeys.chatAutoReplyCloses,
                onPressed: () => _pick(opening: false),
                child: Text(l10n.chatAutoReplyCloses(_draft.closes)),
              ),
            ],
          ),
          if (_error case final error?) ...[
            AppSpace.gapSm,
            Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          AppSpace.gapLg,
          FilledButton(
            key: AppWidgetKeys.chatAutoReplySave,
            onPressed: _saving ? null : _save,
            child: Text(l10n.chatAutoReplySave),
          ),
        ],
      ),
    );
  }
}
