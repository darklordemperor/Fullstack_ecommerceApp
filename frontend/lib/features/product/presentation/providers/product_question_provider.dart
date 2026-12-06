import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/product/data/repositories/product_question_repository_impl.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_question_model.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/product_question_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'product_question_provider.g.dart';

@Riverpod(keepAlive: true)
ProductQuestionRepository productQuestionRepository(Ref ref) =>
    ProductQuestionRepositoryImpl(ref.read(dioProvider));

/// A product's public questions, a page at a time, newest first.
@riverpod
class ProductQuestions extends _$ProductQuestions with PagedListNotifier<ProductQuestionModel> {
  @override
  Future<PagedList<ProductQuestionModel>> build(String productId) {
    ref.watch(productQuestionRepositoryProvider);
    return firstPage();
  }

  @override
  Future<PagedList<ProductQuestionModel>> fetchPage(int page) =>
      ref.read(productQuestionRepositoryProvider).questions(productId, page: page);

  @override
  Object keyOf(ProductQuestionModel item) => item.id;
}

/// Questions on the signed-in seller's products, unanswered first.
@Riverpod(keepAlive: true)
class SellerQuestions extends _$SellerQuestions with PagedListNotifier<ProductQuestionModel> {
  @override
  Future<PagedList<ProductQuestionModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(productQuestionRepositoryProvider);
    return firstPage();
  }

  @override
  Future<PagedList<ProductQuestionModel>> fetchPage(int page) =>
      ref.read(productQuestionRepositoryProvider).sellerQuestions(page: page);

  @override
  Object keyOf(ProductQuestionModel item) => item.id;
}

/// One running question or answer and the serials screens listen to.
class ProductQuestionMutationState {
  const ProductQuestionMutationState({
    this.running = false,
    this.askedSerial = 0,
    this.answeredSerial = 0,
    this.errorSerial = 0,
    this.error,
  });

  final bool running;
  final int askedSerial;
  final int answeredSerial;
  final int errorSerial;
  final Object? error;
}

@Riverpod(keepAlive: true)
class ProductQuestionMutation extends _$ProductQuestionMutation {
  @override
  ProductQuestionMutationState build() {
    ref.watch(sessionEpochProvider);
    return const ProductQuestionMutationState();
  }

  Future<void> ask(String productId, String question) => _run(
        () async {
          await ref.read(productQuestionRepositoryProvider).ask(productId, question);
          ref.invalidate(productQuestionsProvider(productId));
        },
        asked: true,
      );

  Future<void> answer(String questionId, String answer) => _run(
        () async {
          await ref.read(productQuestionRepositoryProvider).answer(questionId, answer);
          ref.invalidate(sellerQuestionsProvider);
        },
        asked: false,
      );

  Future<void> _run(Future<void> Function() action, {required bool asked}) async {
    if (state.running) return;
    state = ProductQuestionMutationState(
      running: true,
      askedSerial: state.askedSerial,
      answeredSerial: state.answeredSerial,
      errorSerial: state.errorSerial,
    );
    try {
      await action();
      if (!ref.mounted) return;
      state = ProductQuestionMutationState(
        askedSerial: state.askedSerial + (asked ? 1 : 0),
        answeredSerial: state.answeredSerial + (asked ? 0 : 1),
        errorSerial: state.errorSerial,
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = ProductQuestionMutationState(
        askedSerial: state.askedSerial,
        answeredSerial: state.answeredSerial,
        errorSerial: state.errorSerial + 1,
        error: error,
      );
    }
  }
}
