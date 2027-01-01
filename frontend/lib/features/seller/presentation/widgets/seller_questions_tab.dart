import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_question_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_question_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shoppers' questions on the seller's products, unanswered first, each with
/// a button to answer (or edit the answer).
@visibleForTesting
class SellerQuestionsTab extends ConsumerWidget {
  const SellerQuestionsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    ref.listen(productQuestionMutationProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        final error = next.error ?? StateError('Answer failed');
        ref.read(appMessengerProvider).show(context, friendlyError(error, l10n));
      }
      if (next.answeredSerial != (previous?.answeredSerial ?? 0)) {
        ref.read(appMessengerProvider).show(context, l10n.answerSaved);
      }
    });
    final questions = ref.watch(sellerQuestionsProvider);
    final busy = ref.watch(productQuestionMutationProvider.select((state) => state.running));
    return questions.when(
      loading: () => const AppSkeletonList(),
      error: (error, _) => AppErrorState(
        message: friendlyError(error, l10n),
        onRetry: () => ref.invalidate(sellerQuestionsProvider),
      ),
      data: (page) {
        if (page.items.isEmpty) {
          return AppEmptyState(
            icon: Icons.question_answer_outlined,
            title: l10n.sellerQuestionsTab,
            message: l10n.noSellerQuestions,
          );
        }
        return AppSectionedList(
          padding: const EdgeInsets.all(AppSpace.md),
          itemCount: page.items.length,
          itemBuilder: (context, index) {
            final question = page.items[index];
            return Card(
              child: Padding(
                padding: const EdgeInsets.only(left: 14, top: 10, right: 8),
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    if (question.productName case final name?)
                      Text(
                        name,
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(color: Theme.of(context).colorScheme.primary),
                      ),
                    ProductQuestionTile(
                      question: question.question,
                      askedBy: question.customerName,
                      answer: question.answer,
                      trailing: TextButton(
                        key: AppWidgetKeys.sellerAnswerQuestionButton,
                        onPressed: busy
                            ? null
                            : () => _answer(
                                context,
                                ref,
                                questionId: question.id,
                                currentAnswer: question.answer,
                              ),
                        child: Text(question.isAnswered ? l10n.editAnswer : l10n.answerQuestion),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          trailing: [
            AppLoadMoreFooter(
              hasMore: page.hasMore,
              loading: page.loadingMore,
              failed: page.loadMoreFailed,
              onLoadMore: () => ref.read(sellerQuestionsProvider.notifier).loadMore(),
            ),
          ],
        );
      },
    );
  }

  /// Opens the answer dialog and sends the answer it returns.
  Future<void> _answer(
    BuildContext context,
    WidgetRef ref, {
    required String questionId,
    required String? currentAnswer,
  }) async {
    final l10n = context.l10n;
    final answer = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'answer-product-question'),
      builder: (_) => ProductTextEntryDialog(
        title: currentAnswer == null ? l10n.answerQuestion : l10n.editAnswer,
        label: l10n.answerFieldLabel,
        minLength: 2,
        maxLength: 1000,
        initialText: currentAnswer ?? '',
      ),
    );
    if (answer == null) return;
    await ref.read(productQuestionMutationProvider.notifier).answer(questionId, answer);
  }
}
