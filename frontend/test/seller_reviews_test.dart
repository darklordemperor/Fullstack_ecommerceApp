import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_review_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_review_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_reviews_tab.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  testWidgets('a seller replies, sees it under all reviews and takes it back', (tester) async {
    final repository = _Reviews();
    await _pump(tester, repository);
    expect(find.text('Lamp'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.sellerReplyToReview('r1')));
    await tester.pumpUntilSettled();
    await tester.enterText(
      find.byKey(AppWidgetKeys.productTextEntryField),
      'Thank you, we send you a new bulb.',
    );
    await tester.tap(find.byKey(AppWidgetKeys.productTextEntrySubmit));
    await tester.pumpUntilSettled();
    expect(repository.savedReply, 'Thank you, we send you a new bulb.');
    expect(find.text('Every review has a reply.'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pumpUntilSettled();
    expect(find.text('Thank you, we send you a new bulb.'), findsOneWidget);
    expect(find.text('Reply from the shop'), findsOneWidget);
    await tester.tap(find.text('Remove reply'));
    await tester.pumpUntilSettled();
    expect(repository.savedReply, isNull);
    expect(find.text('Reply from the shop'), findsNothing);
  });

  testWidgets('a failed reply is reported and the review keeps waiting', (tester) async {
    final repository = _Reviews()..fails = true;
    await _pump(tester, repository);
    await tester.tap(find.byKey(AppWidgetKeys.sellerReplyToReview('r1')));
    await tester.pumpUntilSettled();
    await tester.enterText(find.byKey(AppWidgetKeys.productTextEntryField), 'Thank you!');
    await tester.tap(find.byKey(AppWidgetKeys.productTextEntrySubmit));
    await tester.pumpUntilSettled();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Lamp'), findsOneWidget);
  });
}

Future<void> _pump(WidgetTester tester, _Reviews repository) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sellerReviewRepositoryProvider.overrideWithValue(repository)],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SellerReviewsTab()),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

/// One review; `unreplied` hides it once it has a reply, like the server.
class _Reviews implements SellerReviewRepository {
  String? savedReply;
  bool fails = false;

  @override
  Future<PagedList<ReviewModel>> reviews({required bool unrepliedOnly, int page = 1}) async =>
      PagedList([
        if (!unrepliedOnly || savedReply == null)
          .fromJson({
            'id': 'r1',
            'product_id': 'p1',
            'product_name': 'Lamp',
            'customer_name': 'Ada',
            'rating': 3,
            'title': 'Too dim',
            'body': 'Not very bright.',
            'seller_reply': savedReply,
          }),
      ]);

  @override
  Future<void> reply(String reviewId, String text) async {
    if (fails) throw StateError('offline');
    savedReply = text;
  }

  @override
  Future<void> removeReply(String reviewId) async => savedReply = null;
}
