import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/content_report_repository.dart';

/// Dio-backed implementation of [ContentReportRepository].
class ContentReportRepositoryImpl implements ContentReportRepository {
  ContentReportRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<void> report({
    required ContentReportTarget target,
    required String targetId,
    required ContentReportDraft draft,
  }) async {
    await _dio.post<Object?>(
      '/reports',
      data: {
        'target_type': target.apiValue,
        'target_id': targetId,
        'reason': draft.reason.apiValue,
        'note': draft.note.trim(),
      },
    );
  }
}
