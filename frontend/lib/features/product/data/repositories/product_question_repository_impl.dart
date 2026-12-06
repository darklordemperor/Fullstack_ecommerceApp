import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_question_model.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/product_question_repository.dart';

/// Dio-backed implementation of [ProductQuestionRepository].
class ProductQuestionRepositoryImpl implements ProductQuestionRepository {
  ProductQuestionRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<PagedList<ProductQuestionModel>> questions(String productId, {int page = 1}) async {
    final response = await _dio.get<Object?>(
      '/products/$productId/questions',
      queryParameters: listPageQuery(page),
    );
    return apiPagedList(response, ProductQuestionModel.fromJson);
  }

  @override
  Future<ProductQuestionModel> ask(String productId, String question) async {
    final response = await _dio.post<Object?>(
      '/products/$productId/questions',
      data: {'question': question},
    );
    return ProductQuestionModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<PagedList<ProductQuestionModel>> sellerQuestions({int page = 1}) async {
    final response = await _dio.get<Object?>(
      '/seller/questions',
      queryParameters: listPageQuery(page),
    );
    return apiPagedList(response, ProductQuestionModel.fromJson);
  }

  @override
  Future<ProductQuestionModel> answer(String questionId, String answer) async {
    final response = await _dio.put<Object?>(
      '/seller/questions/$questionId/answer',
      data: {'answer': answer},
    );
    return ProductQuestionModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
