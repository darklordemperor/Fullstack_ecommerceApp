import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_moderation_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_question_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Product questions matching the admin search, with audited removal; the
/// asker is told the reason chosen.
class AdminQuestionsTab extends ConsumerWidget {
  const AdminQuestionsTab({super.key});

  Future<void> remove(BuildContext context, WidgetRef ref, String questionId) async {
    final l10n = context.l10n;
    final reason = await AdminRemovalDialog.show(
      context,
      routeName: 'confirm-admin-question-remove',
      title: l10n.adminRemoveQuestionTitle,
      message: l10n.adminRemoveQuestionMessage,
      confirmLabel: l10n.adminRemoveQuestion,
    );
    if (reason == null || !context.mounted) return;
    await ref.read(adminModerationProvider.notifier).removeQuestion(questionId, reason: reason);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final questions = ref.watch(adminQuestionsProvider);
    final busy = ref.watch(adminModerationProvider.select((state) => state.isRunning));
    return questions.when(
      loading: () => const AppSkeletonList(),
      error: (error, _) => AppErrorState(
        message: friendlyError(error),
        onRetry: () => ref.invalidate(adminQuestionsProvider),
      ),
      data: (page) => AdminModerationList(
        header: const SizedBox.shrink(),
        emptyTitle: l10n.noAdminQuestions,
        onRefresh: () => ref.refresh(adminQuestionsProvider.future),
        footer: AppLoadMoreFooter(
          hasMore: page.hasMore,
          loading: page.loadingMore,
          failed: page.loadMoreFailed,
          onLoadMore: () => ref.read(adminQuestionsProvider.notifier).loadMore(),
        ),
        children: [
          for (final question in page.items)
            Card(
              key: ValueKey<String>('admin-question-${question.id}'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (question.productName case final name?)
                      Text(
                        name,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                    ProductQuestionTile(
                      question: question.question,
                      askedBy: question.customerName,
                      answer: question.answer,
                      trailing: TextButton(
                        key: AppWidgetKeys.adminRemoveQuestion(question.id),
                        onPressed: busy ? null : () => remove(context, ref, question.id),
                        child: Text(l10n.adminRemoveQuestion),
                      ),
                    ),
                    AppSpace.gapXs,
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
