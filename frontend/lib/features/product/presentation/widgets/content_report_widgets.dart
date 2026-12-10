import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The shopper-facing wording of a report reason.
String contentReportReasonLabel(AppLocalizations l10n, ContentReportReason reason) =>
    switch (reason) {
      ContentReportReason.spam => l10n.reportReasonSpam,
      ContentReportReason.offensive => l10n.reportReasonOffensive,
      ContentReportReason.offTopic => l10n.reportReasonOffTopic,
      ContentReportReason.personalInfo => l10n.reportReasonPersonalInfo,
      ContentReportReason.other => l10n.reportReasonOther,
    };

/// A flag button that opens the report dialog for one review or question.
class ContentReportButton extends StatelessWidget {
  const ContentReportButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  // No compact density: Android's TalkBack guideline asks for a 48 dp
  // target, and the native audit found the compact 40 dp one.
  Widget build(BuildContext context) => IconButton(
    tooltip: context.l10n.reportContent,
    onPressed: onPressed,
    icon: const Icon(Icons.outlined_flag_rounded, size: 20),
  );
}

/// The reasons as radio buttons, in the API's order. [selected] and
/// [onChanged] use the API values (`spam`, `off_topic`, ...).
class ContentReportReasonPicker extends StatelessWidget {
  const ContentReportReasonPicker({super.key, required this.selected, required this.onChanged});

  final String? selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return RadioGroup<String>(
      groupValue: selected,
      onChanged: (reason) {
        if (reason != null) onChanged(reason);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final reason in ContentReportReason.values)
            RadioListTile<String>(
              key: AppWidgetKeys.reportReason(reason.apiValue),
              value: reason.apiValue,
              contentPadding: EdgeInsets.zero,
              title: Text(contentReportReasonLabel(l10n, reason)),
            ),
        ],
      ),
    );
  }
}

/// Asks why a review, question or chat message (by its API type, `review`,
/// `question` or `chat_message`) is being reported. Pops a [ContentReportDraft], or null when cancelled.
class ContentReportDialog extends StatefulWidget {
  const ContentReportDialog({super.key, required this.targetType});

  final String targetType;

  static Future<ContentReportDraft?> show(BuildContext context, ContentReportTarget target) =>
      showDialog<ContentReportDraft>(
        context: context,
        routeSettings: const RouteSettings(name: 'report-content'),
        builder: (_) => ContentReportDialog(targetType: target.apiValue),
      );

  @override
  State<ContentReportDialog> createState() => _ContentReportDialogState();
}

class _ContentReportDialogState extends State<ContentReportDialog> {
  final formKey = GlobalKey<FormState>();
  final note = TextEditingController();
  ContentReportReason? reason;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final chosen = reason;
    return AlertDialog(
      title: Text(switch (ContentReportTarget.fromApi(widget.targetType)) {
        ContentReportTarget.review => l10n.reportReviewTitle,
        ContentReportTarget.question => l10n.reportQuestionTitle,
        ContentReportTarget.chatMessage => l10n.reportChatMessageTitle,
      }),
      scrollable: true,
      content: SizedBox(
        width: 480,
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.reportIntro),
              const SizedBox(height: 8),
              ContentReportReasonPicker(
                selected: chosen?.apiValue,
                onChanged: (value) => setState(() => reason = ContentReportReason.fromApi(value)),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: AppWidgetKeys.reportNote,
                controller: note,
                minLines: 2,
                maxLines: 4,
                maxLength: ContentReportLimits.noteMaxLength,
                decoration: InputDecoration(labelText: l10n.reportNoteLabel),
                validator: (value) =>
                    chosen == null || ContentReportLimits.noteValid(chosen, value ?? '')
                    ? null
                    : l10n.reportNoteRequired,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(
          key: AppWidgetKeys.reportSubmit,
          onPressed: chosen == null
              ? null
              : () {
                  if (formKey.currentState?.validate() != true) return;
                  Navigator.of(context)
                      .pop(ContentReportDraft(reason: chosen, note: note.text.trim()));
                },
          child: Text(l10n.reportSubmit),
        ),
      ],
    );
  }
}

/// The message for a failed report: the API's refusals in the app's words.
String contentReportError(AppLocalizations l10n, Object? error) {
  if (error case DioException(response: Response(data: {'code': final String code}))) {
    switch (code) {
      case 'own_content':
        return l10n.reportOwnContent;
      case 'already_reported':
        return l10n.reportAlreadySent;
      case 'invalid_report':
        return l10n.reportInvalid;
    }
  }
  return friendlyError(error ?? StateError('Report failed'));
}
