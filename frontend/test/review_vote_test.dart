import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/growth/data/repositories/growth_repository_impl.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/data/repositories/review_vote_repository_impl.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/review_vote_repository.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/review_vote_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_reviews_section.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_vote_widgets.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:ecommerce_frontend/l10n/app_localizations_en.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

class _Votes implements ReviewVoteRepository {
  final sent = <String>[];
  DioException? failWith;

  @override
  Future<Set<String>> votedIn(String productId) async => {'r1'};

  @override
  Future<void> setHelpful(String reviewId, {required bool helpful}) async {
    if (failWith case final error?) throw error;
    sent.add('$reviewId $helpful');
  }
}

DioException _refusal(String code) {
  final options = RequestOptions(path: '/reviews/r2/helpful');
  return .badResponse(
    statusCode: 403,
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: 403,
      data: {'error': 'refused', 'code': code},
    ),
  );
}

class _SignedIn extends Auth {
  @override
  AuthState build() => const Authenticated(
    UserModel(
      id: 'customer-1',
      name: 'Test',
      lastname: 'Customer',
      age: 25,
      gender: 'Other',
      email: 'test@example.com',
      role: ['customer'],
    ),
  );
}

class _RecordingOrder extends ProductReviewOrder {
  _RecordingOrder(this.shown);

  final List<ReviewOrder> shown;

  @override
  void show(ReviewOrder order) {
    shown.add(order);
    super.show(order);
  }
}

const _page = ReviewPageModel(items: [], meta: .empty, average: 0, count: 0);

void main() {
  test('the repository reads votes and sends them as PUT and DELETE', () async {
    final sent = <String>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            sent.add('${options.method} ${options.path}');
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'data': ['r1', 'r2'],
                },
              ),
            );
          },
        ),
      );
    final repository = ReviewVoteRepositoryImpl(dio);

    expect(await repository.votedIn('p1'), {'r1', 'r2'});
    await repository.setHelpful('r1', helpful: true);
    await repository.setHelpful('r1', helpful: false);

    expect(sent, [
      'GET /products/p1/reviews/helpful',
      'PUT /reviews/r1/helpful',
      'DELETE /reviews/r1/helpful',
    ]);
  });

  group('votes on a product', () {
    late _Votes votes;
    late ProviderContainer container;

    setUp(() async {
      votes = _Votes();
      container = ProviderContainer.test(
        overrides: [
          reviewVoteRepositoryProvider.overrideWithValue(votes),
          reviewsProvider('p1').overrideWith((ref) async => _page),
        ],
      )..listen(helpfulReviewsProvider('p1'), (_, _) {});
      await container.read(helpfulReviewsProvider('p1').future);
    });

    ReviewVotes current() => container.read(helpfulReviewsProvider('p1')).requireValue;

    test('change the count at once and go back to where they were', () async {
      final notifier = container.read(helpfulReviewsProvider('p1').notifier);

      await notifier.toggle('r1');
      expect(current().mine, isEmpty);
      expect(current().countOf('r1', 4), 3);
      await notifier.toggle('r1');
      expect(current().countOf('r1', 4), 4);
      await notifier.toggle('r2');
      expect(current().mine, {'r1', 'r2'});
      expect(current().countOf('r2', 0), 1);
      expect(votes.sent, ['r1 false', 'r1 true', 'r2 true']);
    });

    test('a refused vote is taken back and explained', () async {
      votes.failWith = _refusal('own_review_vote');

      await expectLater(
        container.read(helpfulReviewsProvider('p1').notifier).toggle('r2'),
        throwsA(isA<DioException>()),
      );

      expect(current().mine, {'r1'});
      expect(current().countOf('r2', 5), 5);
      final l10n = AppLocalizationsEn();
      expect(reviewVoteError(l10n, _refusal('own_review_vote')), l10n.reviewOwnVote);
      expect(reviewVoteError(l10n, _refusal('rate_limited')), isNot(l10n.reviewOwnVote));
    });
  });

  testWidgets('the section orders reviews and counts a tapped vote', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final votes = _Votes();
    final asked = <ReviewOrder>[];
    ReviewModel review(String id, int helpful) => .fromJson({
      'id': id,
      'customer_name': 'Somchai',
      'rating': 5,
      'title': 'Title $id',
      'body': 'Good lamp, bright.',
      'helpful_count': helpful,
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_SignedIn.new),
          reviewVoteRepositoryProvider.overrideWithValue(votes),
          productReviewOrderProvider('p1').overrideWith(() => _RecordingOrder(asked)),
          reviewsProvider('p1').overrideWith((ref) async {
            return ReviewPageModel(
              items: [review('r1', 4), review('r2', 0)],
              meta: .empty,
              average: 5,
              count: 2,
            );
          }),
          reviewEligibilityProvider('p1').overrideWith(
            (ref) async => const ReviewEligibilityModel(eligible: false, reason: 'none'),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('th'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProductReviewsSection(productId: 'p1', onWriteReview: () {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpUntilSettled();

    expect(find.text('มีประโยชน์ (4)'), findsOneWidget);
    // The button says whether it is on; the review around it is not a switch.
    expect(
      tester.getSemantics(find.byKey(AppWidgetKeys.reviewHelpful('r2'))),
      isSemantics(isButton: true, hasToggledState: true, isToggled: false, hasTapAction: true),
    );
    expect(
      find.semantics.byPredicate(
        (node) =>
            node.label.contains('Title r2') &&
            node.getSemanticsData().flagsCollection.isToggled != .none,
      ),
      findsNothing,
    );
    await tester.tap(find.byKey(AppWidgetKeys.reviewHelpful('r2')));
    await tester.pumpUntilSettled();
    expect(find.text('มีประโยชน์ (1)'), findsOneWidget);
    expect(votes.sent, ['r2 true']);

    await tester.tap(find.byKey(AppWidgetKeys.reviewOrder('helpful')));
    await tester.pumpUntilSettled();
    expect(asked, [ReviewOrder.helpful]);
  });

  testWidgets('reviews are narrowed by stars and photos, and shown again', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final asked = <String>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final query = options.queryParameters;
            asked.add('${query['rating']} ${query['photos']}');
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'data': {
                    'items': [
                      if (query['photos'] == null)
                        {'id': 'r1', 'customer_name': 'Somchai', 'rating': 2, 'title': 'Dim'},
                    ],
                    'summary': {
                      'average': 3.5,
                      'count': 2,
                      'stars': {'1': 0, '2': 1, '3': 0, '4': 0, '5': 1},
                      'with_photos': 1,
                    },
                  },
                },
              ),
            );
          },
        ),
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [growthRepositoryProvider.overrideWithValue(GrowthRepositoryImpl(dio))],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProductReviewsSection(productId: 'p1', onWriteReview: () {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.reviewStars(5)), findsOneWidget);
    expect(find.text('3.5'), findsOneWidget);
    expect(find.text('2 reviews'), findsOneWidget);
    // Nobody gave three stars, so there is nothing to show for them.
    await tester.tap(find.byKey(AppWidgetKeys.reviewStars(3)));
    expect(find.bySemanticsLabel(RegExp('2 stars, 1 review')), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.reviewStars(2)));
    await tester.pumpUntilSettled();
    expect(find.text('Dim'), findsOneWidget);
    await tester.tap(find.byKey(AppWidgetKeys.reviewPhotosOnly));
    await tester.pumpUntilSettled();
    expect(find.text('No reviews match this choice.'), findsOneWidget);
    await tester.tap(find.text('Show all reviews'));
    await tester.pumpUntilSettled();
    expect(find.text('Dim'), findsOneWidget);
    expect(asked, ['null null', '2 null', '2 true', 'null null']);
  });

  testWidgets('reading on shows the rest of the page, then the next page', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 6000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    bool offline = true;
    final pages = <Object?>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final page = options.queryParameters['page'] as int;
            pages.add(page);
            if (page == 2 && offline) {
              offline = false;
              handler.reject(DioException(requestOptions: options));
              return;
            }
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'data': {
                    'items': [
                      // The second page repeats the last review of the first.
                      for (final id in page == 1 ? const [1, 2, 3, 4, 5, 6] : const [6, 7])
                        {'id': 'r$id', 'customer_name': 'C', 'rating': 4, 'title': 'Review $id'},
                    ],
                    'meta': {'page': page, 'total': 7, 'total_pages': 2, 'has_next': page == 1},
                    'summary': {
                      'average': 4,
                      'count': 7,
                      'stars': {'4': 7},
                    },
                  },
                },
              ),
            );
          },
        ),
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [growthRepositoryProvider.overrideWithValue(GrowthRepositoryImpl(dio))],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProductReviewsSection(productId: 'p1', onWriteReview: () {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    expect(find.text('Review 5'), findsOneWidget);
    expect(find.text('Review 6'), findsNothing);

    await tester.tap(find.byKey(AppWidgetKeys.reviewsShowMore));
    await tester.pumpUntilSettled();
    expect(find.text('Review 6'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.loadMoreButton));
    await tester.pumpUntilSettled();
    expect(find.text('Could not load more. Check your connection and try again.'), findsOneWidget);
    await tester.tap(find.byKey(AppWidgetKeys.loadMoreButton));
    await tester.pumpUntilSettled();
    expect(find.text('Review 6'), findsOneWidget);
    expect(find.text('Review 7'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.loadMoreButton), findsNothing);
    expect(pages, [1, 2, 2]);

    // Another order starts from the beginning.
    await tester.tap(find.byKey(AppWidgetKeys.reviewOrder('helpful')));
    await tester.pumpUntilSettled();
    expect(find.text('Review 6'), findsNothing);
  });

  test('a review without a count has no votes yet', () {
    expect(ReviewModel.fromJson(const {'id': 'r1'}).helpfulCount, 0);
    expect(ReviewModel.fromJson(const {'id': 'r1', 'helpful_count': 7}).helpfulCount, 7);
    expect(AppWidgetKeys.reviewHelpful('r1').value, 'review-helpful-r1');
  });
}
