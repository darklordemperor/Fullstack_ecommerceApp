import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/reported_content.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/product/data/repositories/content_report_repository_impl.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_question_model.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/content_report_repository.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/content_report_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_question_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/screens/product_detail_screen.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/content_report_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_question_widgets.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/product_question_fakes.dart';

class _RecordingReports implements ContentReportRepository {
  final sent = <String>[];
  DioException? failWith;

  @override
  Future<void> report({
    required ContentReportTarget target,
    required String targetId,
    required ContentReportDraft draft,
  }) async {
    if (failWith case final error?) throw error;
    sent.add('${target.apiValue} $targetId ${draft.reason.apiValue} ${draft.note}');
  }
}

DioException _refusal(String code) {
  final options = RequestOptions(path: '/reports');
  return DioException.badResponse(
    statusCode: 409,
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: 409,
      data: {'error': 'refused', 'code': code},
    ),
  );
}

Widget _app(Widget child, {ProviderContainer? container, Locale locale = const Locale('en')}) {
  final app = MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
  return container == null
      ? ProviderScope(child: app)
      : UncontrolledProviderScope(container: container, child: app);
}

void main() {
  test('the repository posts the report with the trimmed note', () async {
    RequestOptions? sent;
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            sent = options;
            handler.resolve(
              Response(requestOptions: options, statusCode: 201, data: <String, Object?>{}),
            );
          },
        ),
      );
    await ContentReportRepositoryImpl(dio).report(
      target: ContentReportTarget.question,
      targetId: 'q1',
      draft: const ContentReportDraft(reason: ContentReportReason.offTopic, note: '  Not it  '),
    );
    expect(sent?.method, 'POST');
    expect(sent?.path, '/reports');
    expect(sent?.data, {
      'target_type': 'question',
      'target_id': 'q1',
      'reason': 'off_topic',
      'note': 'Not it',
    });
  });

  test('the mutation counts sent reports and keeps refusals', () async {
    final reports = _RecordingReports();
    final container = ProviderContainer.test(
      overrides: [contentReportRepositoryProvider.overrideWithValue(reports)],
    );
    final mutation = container.read(contentReportMutationProvider.notifier);
    await mutation.report(
      ContentReportTarget.review,
      'r1',
      const ContentReportDraft(reason: ContentReportReason.spam),
    );
    expect(reports.sent, ['review r1 spam ']);
    expect(container.read(contentReportMutationProvider).sentSerial, 1);

    reports.failWith = _refusal('already_reported');
    await mutation.report(
      ContentReportTarget.review,
      'r1',
      const ContentReportDraft(reason: ContentReportReason.spam),
    );
    final state = container.read(contentReportMutationProvider);
    expect((state.sentSerial, state.errorSerial, state.running), (1, 1, false));
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(contentReportError(l10n, state.error), 'You already reported this.');
    expect(contentReportError(l10n, _refusal('own_content')), contains('your own'));
    expect(contentReportError(l10n, _refusal('invalid_report')), contains('500'));
  });

  test('note rules match the API', () {
    expect(ContentReportLimits.noteValid(ContentReportReason.spam, ''), isTrue);
    expect(ContentReportLimits.noteValid(ContentReportReason.other, 'too short'), isFalse);
    expect(ContentReportLimits.noteValid(ContentReportReason.other, 'Ten chars!'), isTrue);
    expect(ContentReportLimits.noteValid(ContentReportReason.spam, 'ก' * 501), isFalse);
    expect(ContentReportReason.fromApi('nonsense'), ContentReportReason.other);
  });

  testWidgets('the dialog needs a reason, and a note for "something else"', (tester) async {
    ContentReportDraft? result;
    var closed = false;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await ContentReportDialog.show(context, ContentReportTarget.review);
              closed = true;
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Report this review'), findsOneWidget);
    final submit = find.byKey(AppWidgetKeys.reportSubmit);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);

    await tester.tap(find.byKey(AppWidgetKeys.reportReason('other')));
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Describe the problem in at least 10 characters.'), findsOneWidget);
    expect(closed, isFalse);

    await tester.enterText(find.byKey(AppWidgetKeys.reportNote), '  Copied from another shop  ');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result?.reason, ContentReportReason.other);
    expect(result?.note, 'Copied from another shop');
  });

  testWidgets('questions and reviews show a report button only when reporting is offered', (
    tester,
  ) async {
    final reported = <String>[];
    final question = ProductQuestionModel.fromJson({
      'id': 'q1',
      'product_id': 'p1',
      'customer_name': 'Grace',
      'question': 'Is the cable included?',
      'created_at': '2026-12-06T00:00:00Z',
    });
    final container = ProviderContainer.test(
      overrides: [
        productQuestionRepositoryProvider.overrideWithValue(
          FakeProductQuestionRepository([question]),
        ),
      ],
    );
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            ProductQuestionsSection(productId: 'p1', onAskQuestion: () {}, onReport: reported.add),
            ProductReviewTile(
              customerName: 'Ada',
              verifiedPurchase: true,
              rating: 4,
              title: 'Good',
              body: 'Works well.',
              reportButtonKey: AppWidgetKeys.reviewReport('r1'),
              onReport: () => reported.add('r1'),
            ),
            const ProductReviewTile(
              customerName: 'Bo',
              verifiedPurchase: true,
              rating: 5,
              title: 'Great',
              body: 'No report button here.',
            ),
          ],
        ),
        container: container,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AppWidgetKeys.questionReport('q1')));
    await tester.tap(find.byKey(AppWidgetKeys.reviewReport('r1')));
    expect(reported, ['q1', 'r1']);
    expect(find.byTooltip('Report'), findsNWidgets(2));
    // The native screen-reader audit found these at 40 dp.
    final semantics = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    semantics.dispose();
  });

  test('the admin queue row reads counts and picks the top reason', () {
    final row = ReportedContentModel.fromJson({
      'target_type': 'question',
      'target_id': 'q1',
      'reasons': {'spam': 1, 'offensive': 2, 'mystery': 4},
      'notes': ['Rude'],
      'report_count': 7,
    });
    expect(row.target, ContentReportTarget.question);
    expect(row.reasons[ContentReportReason.other], 4);
    expect(row.topReason, ContentReportReason.other);
    expect(row.photos, isEmpty);
    expect(
      ReportedContentModel.fromJson({
        'reasons': {'spam': 2, 'offensive': 2},
      }).topReason,
      ContentReportReason.spam,
    );
  });

  test('removal notifications are worded in the app language', () {
    const removed = AppNotificationModel(
      id: 'n1',
      type: 'content_removed',
      title: 'Your review was removed',
      body: 'On "Lamp", removed for spam.',
      data: {'product_id': 'p1', 'reason': 'personal_info', 'removed': 'review_photo'},
      readAt: null,
      createdAt: null,
    );
    expect(removed.productIdToOpen, 'p1');
    final en = notificationText(lookupAppLocalizations(const Locale('en')), removed);
    expect(en, (
      'A photo was removed from your review',
      'Removed for: Personal information. Tap to open the product.',
    ));
    final th = notificationText(lookupAppLocalizations(const Locale('th')), removed);
    expect(th.$1, 'รูปในรีวิวของคุณถูกลบ');
    expect(th.$2, contains('ข้อมูลส่วนตัว'));

    const other = AppNotificationModel(
      id: 'n2',
      type: 'payment',
      title: 'Paid',
      body: 'Thanks',
      data: {},
      readAt: null,
      createdAt: null,
    );
    expect(notificationText(lookupAppLocalizations(const Locale('th')), other), ('Paid', 'Thanks'));
  });
}
