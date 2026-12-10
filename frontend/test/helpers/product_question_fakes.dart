import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_question_model.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/product_question_repository.dart';

/// In-memory questions: asking adds one, answering sets its answer.
class FakeProductQuestionRepository implements ProductQuestionRepository {
  FakeProductQuestionRepository([List<ProductQuestionModel> seed = const []]) : items = [...seed];

  final List<ProductQuestionModel> items;

  @override
  Future<PagedList<ProductQuestionModel>> questions(String productId, {int page = 1}) async =>
      PagedList(items.where((item) => item.productId == productId).toList());

  @override
  Future<ProductQuestionModel> ask(String productId, String question) async {
    final asked = ProductQuestionModel(
      id: 'q${items.length + 1}',
      productId: productId,
      productName: null,
      customerName: 'Test Customer',
      question: question,
      answer: null,
      answeredAt: null,
      createdAt: null,
    );
    items.insert(0, asked);
    return asked;
  }

  @override
  Future<PagedList<ProductQuestionModel>> sellerQuestions({int page = 1}) async =>
      PagedList([...items]);

  @override
  Future<ProductQuestionModel> answer(String questionId, String answer) async {
    final index = items.indexWhere((item) => item.id == questionId);
    final question = items[index];
    final answered = ProductQuestionModel(
      id: question.id,
      productId: question.productId,
      productName: question.productName,
      customerName: question.customerName,
      question: question.question,
      answer: answer,
      answeredAt: null,
      createdAt: question.createdAt,
    );
    items[index] = answered;
    return answered;
  }
}
