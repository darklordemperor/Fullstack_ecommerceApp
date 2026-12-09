import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';

/// Domain contract for reporting reviews and questions to the admins.
abstract interface class ContentReportRepository {
  /// Reports an item once; the API refuses the user's own content
  /// (`own_content`) and a second report (`already_reported`).
  Future<void> report({
    required ContentReportTarget target,
    required String targetId,
    required ContentReportDraft draft,
  });
}
