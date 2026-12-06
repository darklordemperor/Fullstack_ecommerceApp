import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_question_model.dart';

/// Domain contract for public product questions and the seller's answers.
abstract interface class ProductQuestionRepository {
  /// One page (1-based) of a product's questions, newest first.
  Future<PagedList<ProductQuestionModel>> questions(String productId, {int page = 1});
  Future<ProductQuestionModel> ask(String productId, String question);

  /// One page of questions on the signed-in seller's products, unanswered first.
  Future<PagedList<ProductQuestionModel>> sellerQuestions({int page = 1});
  Future<ProductQuestionModel> answer(String questionId, String answer);
}
