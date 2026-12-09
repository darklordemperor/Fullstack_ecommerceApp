import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_question_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/content_report_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Questions & answers" on a product page: the public list, newest first,
/// with Load more, and the button to ask one.
class ProductQuestionsSection extends ConsumerWidget {
  const ProductQuestionsSection({
    super.key,
    required this.productId,
    required this.onAskQuestion,
    this.onReport,
  });

  final String productId;
  final VoidCallback onAskQuestion;

  /// Reports a question (and its answer) by id; null hides the buttons.
  final ValueChanged<String>? onReport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final questions = ref.watch(productQuestionsProvider(productId));
    return AppInfoPanel(
      key: AppWidgetKeys.productQuestionsSection,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Wraps so the button drops under the title on narrow screens and
          // at large text sizes.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                l10n.productQuestionsTitle,
                style:
                    Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
              TextButton.icon(
                key: AppWidgetKeys.productAskQuestionButton,
                onPressed: onAskQuestion,
                icon: const Icon(Icons.help_outline_rounded),
                label: Text(l10n.askAQuestion),
              ),
            ],
          ),
          switch (questions) {
            AsyncData(:final value) when value.items.isEmpty => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(l10n.noProductQuestionsYet),
              ),
            AsyncData(:final value) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final question in value.items)
                    ProductQuestionTile(
                      question: question.question,
                      askedBy: question.customerName,
                      answer: question.answer,
                      trailing: switch (onReport) {
                        final report? => ContentReportButton(
                            key: AppWidgetKeys.questionReport(question.id),
                            onPressed: () => report(question.id),
                          ),
                        null => null,
                      },
                    ),
                  AppLoadMoreFooter(
                    hasMore: value.hasMore,
                    loading: value.loadingMore,
                    failed: value.loadMoreFailed,
                    onLoadMore: () =>
                        ref.read(productQuestionsProvider(productId).notifier).loadMore(),
                  ),
                ],
              ),
            AsyncError(:final error) => AppErrorState(
                message: friendlyError(error),
                onRetry: () => ref.invalidate(productQuestionsProvider(productId)),
              ),
            _ => const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
          },
        ],
      ),
    );
  }
}

/// One question with its answer, or a note that the seller has not answered.
class ProductQuestionTile extends StatelessWidget {
  const ProductQuestionTile({
    super.key,
    required this.question,
    required this.askedBy,
    required this.answer,
    this.trailing,
  });

  final String question;
  final String askedBy;

  /// Null while the seller has not answered.
  final String? answer;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.help_outline_rounded, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(question, style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
              if (trailing case final action?) action,
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 28, top: 2),
            child: Text(
              l10n.questionAskedBy(askedBy),
              style:
                  Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 28, top: 6),
            child: switch (answer) {
              final text? => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.sellerAnswerLabel,
                      style: TextStyle(fontWeight: FontWeight.w800, color: colors.primary),
                    ),
                    Text(text),
                  ],
                ),
              null => Text(
                  l10n.questionAwaitingAnswer,
                  style: TextStyle(fontStyle: FontStyle.italic, color: colors.onSurfaceVariant),
                ),
            },
          ),
          const Divider(height: 24),
        ],
      ),
    );
  }
}

/// A one-field dialog for a question or an answer. It returns the trimmed
/// text with Navigator.pop; the caller sends it.
class ProductTextEntryDialog extends StatefulWidget {
  const ProductTextEntryDialog({
    super.key,
    required this.title,
    required this.label,
    required this.minLength,
    required this.maxLength,
    this.hint,
    this.initialText = '',
  });

  final String title;
  final String label;
  final String? hint;
  final int minLength;
  final int maxLength;
  final String initialText;

  @override
  State<ProductTextEntryDialog> createState() => _ProductTextEntryDialogState();
}

class _ProductTextEntryDialogState extends State<ProductTextEntryDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController text = TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 480,
        child: Form(
          key: formKey,
          child: TextFormField(
            key: AppWidgetKeys.productTextEntryField,
            controller: text,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            maxLength: widget.maxLength,
            decoration: InputDecoration(labelText: widget.label, hintText: widget.hint),
            validator: (value) => switch (value?.trim().length) {
              final length? when length >= widget.minLength => null,
              _ => l10n.questionInvalidLength,
            },
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(
          key: AppWidgetKeys.productTextEntrySubmit,
          onPressed: () {
            if (formKey.currentState?.validate() != true) return;
            Navigator.of(context).pop(text.text.trim());
          },
          child: Text(l10n.submit),
        ),
      ],
    );
  }
}
