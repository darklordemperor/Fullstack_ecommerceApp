import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/product/data/repositories/content_report_repository_impl.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/content_report_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'content_report_provider.g.dart';

@Riverpod(keepAlive: true)
ContentReportRepository contentReportRepository(Ref ref) =>
    ContentReportRepositoryImpl(ref.read(dioProvider));

/// A running report and the serials screens listen to.
class ContentReportState {
  const ContentReportState({
    this.running = false,
    this.sentSerial = 0,
    this.errorSerial = 0,
    this.error,
  });

  final bool running;
  final int sentSerial;
  final int errorSerial;
  final Object? error;
}

/// Sends reports of reviews and questions, one at a time.
@Riverpod(keepAlive: true)
class ContentReportMutation extends _$ContentReportMutation {
  @override
  ContentReportState build() {
    ref.watch(sessionEpochProvider);
    return const ContentReportState();
  }

  Future<void> report(
    ContentReportTarget target,
    String targetId,
    ContentReportDraft draft,
  ) async {
    if (state.running) return;
    state = ContentReportState(
      running: true,
      sentSerial: state.sentSerial,
      errorSerial: state.errorSerial,
    );
    try {
      await ref
          .read(contentReportRepositoryProvider)
          .report(target: target, targetId: targetId, draft: draft);
      if (!ref.mounted) return;
      state = ContentReportState(sentSerial: state.sentSerial + 1, errorSerial: state.errorSerial);
    } catch (error) {
      if (!ref.mounted) return;
      state = ContentReportState(
        sentSerial: state.sentSerial,
        errorSerial: state.errorSerial + 1,
        error: error,
      );
    }
  }
}
