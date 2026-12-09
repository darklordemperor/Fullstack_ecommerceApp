import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';

/// One reported review or question in the admin queue: the item as it is
/// now and what reporters said about it.
class ReportedContentModel {
  const ReportedContentModel({
    required this.target,
    required this.targetId,
    required this.productId,
    required this.productName,
    required this.contentMissing,
    required this.authorName,
    required this.title,
    required this.rating,
    required this.text,
    required this.answer,
    required this.photos,
    required this.status,
    required this.reportCount,
    required this.reasons,
    required this.notes,
    required this.lastReportedAt,
  });

  factory ReportedContentModel.fromJson(Map<String, dynamic> json) {
    final reasons = <ContentReportReason, int>{};
    for (final MapEntry(:key, :value)
        in (json['reasons'] as Map<String, dynamic>? ?? const <String, Object?>{}).entries) {
      final reason = ContentReportReason.fromApi(key);
      reasons[reason] = (reasons[reason] ?? 0) + (value as num? ?? 0).toInt();
    }
    return ReportedContentModel(
      target: ContentReportTarget.fromApi(json['target_type'] as String? ?? ''),
      targetId: json['target_id'] as String? ?? '',
      productId: json['product_id'] as String? ?? '',
      productName: json['product_name'] as String? ?? '',
      contentMissing: json['content_missing'] as bool? ?? false,
      authorName: json['author_name'] as String? ?? '',
      title: json['title'] as String? ?? '',
      rating: (json['rating'] as num? ?? 0).toInt(),
      text: json['text'] as String? ?? '',
      answer: json['answer'] as String?,
      photos: (json['photos'] as List<dynamic>? ?? const <dynamic>[])
          .map((photo) => ReviewPhotoModel.fromJson(Map<String, dynamic>.from(photo as Map)))
          .where((photo) => photo.url.isNotEmpty)
          .toList(growable: false),
      status: json['status'] as String? ?? 'open',
      reportCount: (json['report_count'] as num? ?? 0).toInt(),
      reasons: reasons,
      notes: [for (final note in json['notes'] as List<dynamic>? ?? const <dynamic>[]) '$note'],
      lastReportedAt: DateTime.tryParse(json['last_reported_at'] as String? ?? ''),
    );
  }

  final ContentReportTarget target;
  final String targetId;
  final String productId;
  final String productName;

  /// The item was removed some other way; its text is empty.
  final bool contentMissing;
  final String authorName;

  /// Review title and rating; empty and 0 for questions.
  final String title;
  final int rating;

  /// The review body or the question.
  final String text;

  /// The seller's answer to a question, if any.
  final String? answer;
  final List<ReviewPhotoModel> photos;
  final String status;
  final int reportCount;
  final Map<ContentReportReason, int> reasons;

  /// Latest non-empty notes, newest first.
  final List<String> notes;
  final DateTime? lastReportedAt;

  /// The most reported reason (display order breaks ties): the default
  /// reason an admin gives on removal.
  ContentReportReason get topReason {
    var best = ContentReportReason.other;
    var count = 0;
    for (final reason in ContentReportReason.values) {
      final reported = reasons[reason] ?? 0;
      if (reported > count) {
        best = reason;
        count = reported;
      }
    }
    return best;
  }
}
