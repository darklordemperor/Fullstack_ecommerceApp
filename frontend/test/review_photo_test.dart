import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/media/image_upload.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/review_photo_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/screens/product_detail_screen.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_photo_widgets.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';

/// A 1x1 PNG, so photos render without network access in widget tests.
const _pixel =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

void main() {
  tearDown(() => AppLanguage.currentCode = 'en');

  test('reviews read their photos, and none when the field is missing', () {
    final review = ReviewModel.fromJson({
      'id': 'r1',
      'photos': [
        {'url': '/media/a.jpg', 'thumbnail_url': '/media/a-thumb.jpg'},
        {'url': '', 'thumbnail_url': ''},
      ],
    });
    expect(review.photos.single.thumbnailUrl, '/media/a-thumb.jpg');
    expect(ReviewModel.fromJson({'id': 'r2'}).photos, isEmpty);
  });

  testWidgets('the review form uploads up to three photos and returns them', (tester) async {
    final uploads = _UploadFake();
    ReviewDraft? draft;
    await _pumpForm(tester, uploads, (value) => draft = value);

    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(find.byKey(AppWidgetKeys.reviewAddPhotoButton));
      await tester.tap(find.byKey(AppWidgetKeys.reviewAddPhotoButton));
      await tester.pumpAndSettle();
    }
    expect(uploads.productIds, ['product-1', 'product-1', 'product-1']);
    await tester.ensureVisible(find.byKey(AppWidgetKeys.reviewDraftPhoto(2)));
    expect(find.byKey(AppWidgetKeys.reviewDraftPhoto(2)), findsOneWidget);
    expect(
      find.byKey(AppWidgetKeys.reviewAddPhotoButton),
      findsNothing,
      reason: 'three is the limit',
    );

    await tester.tap(find.byKey(AppWidgetKeys.reviewRemovePhoto(0)));
    await tester.pumpAndSettle();
    expect(find.byKey(AppWidgetKeys.reviewDraftPhoto(2)), findsNothing);
    expect(find.byKey(AppWidgetKeys.reviewAddPhotoButton), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.reviewSubmitButton));
    await tester.pumpAndSettle();
    expect(find.text('Use at least 3 characters.'), findsOneWidget);
    await tester.enterText(find.byKey(AppWidgetKeys.reviewTitleField), 'Lovely mug');
    await tester.enterText(find.byKey(AppWidgetKeys.reviewBodyField), 'Holds a lot of coffee.');
    await tester.tap(find.byKey(AppWidgetKeys.reviewSubmitButton));
    await tester.pumpAndSettle();

    expect(draft?.title, 'Lovely mug');
    // The first photo was removed before saving.
    expect(draft?.photos, ['/media/review-2.jpg', '/media/review-3.jpg']);
  });

  testWidgets('a failed upload explains why and keeps the form open', (tester) async {
    await _pumpForm(tester, _UploadFake(failure: 'image_too_large'), (_) {});
    await tester.ensureVisible(find.byKey(AppWidgetKeys.reviewAddPhotoButton));
    await tester.tap(find.byKey(AppWidgetKeys.reviewAddPhotoButton));
    await tester.pumpAndSettle();
    expect(find.text('That photo is too large. Choose one under 10 MB.'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.reviewDraftPhoto(0)), findsNothing);
    expect(find.byKey(AppWidgetKeys.reviewAddPhotoButton), findsOneWidget);
  });

  testWidgets('review photos open full screen and can be swiped', (tester) async {
    await _pumpReviews(tester);
    expect(find.byKey(AppWidgetKeys.reviewPhotoThumbnail(1)), findsOneWidget);
    expect(find.bySemanticsLabel('Review photo 2 of 2'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.reviewPhotoThumbnail(1)));
    await tester.pumpAndSettle();
    expect(find.byKey(AppWidgetKeys.reviewPhotoViewer), findsOneWidget);
    expect(find.text('2 / 2'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(600, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.reviewPhotoViewerClose));
    await tester.pumpAndSettle();
    expect(find.byKey(AppWidgetKeys.reviewPhotoViewer), findsNothing);
  });

  testWidgets('photos fit in Thai at 200% text on a narrow phone', (tester) async {
    await _pumpReviews(tester, language: 'th', size: const Size(360, 800), textScale: 2);
    expect(tester.takeException(), isNull);
    // A new ProviderScope with other overrides needs the old one gone first.
    await tester.pumpWidget(const SizedBox());

    await _pumpForm(
      tester,
      _UploadFake(),
      (_) {},
      language: 'th',
      size: const Size(360, 800),
      textScale: 2,
    );
    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(find.byKey(AppWidgetKeys.reviewAddPhotoButton));
      await tester.tap(find.byKey(AppWidgetKeys.reviewAddPhotoButton));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(AppWidgetKeys.reviewDraftPhoto(2)));
    expect(find.byKey(AppWidgetKeys.reviewDraftPhoto(2)), findsOneWidget);
  });
}

Widget _app({required Widget home, required String language, required double textScale}) {
  AppLanguage.currentCode = language;
  return MaterialApp(
    locale: Locale(language),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: home,
  );
}

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _pumpForm(
  WidgetTester tester,
  _UploadFake uploads,
  ValueChanged<ReviewDraft?> onClosed, {
  String language = 'en',
  Size size = const Size(800, 1200),
  double textScale = 1,
}) async {
  _setSize(tester, size);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub(language)),
        imageUploadRepositoryProvider.overrideWithValue(uploads),
        reviewPhotoPickerProvider.overrideWithValue(_PickerFake()),
      ],
      child: _app(
        language: language,
        textScale: textScale,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () async =>
                    onClosed(await ProductReviewDialog.open(context, 'product-1')),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _pumpReviews(
  WidgetTester tester, {
  String language = 'en',
  Size size = const Size(800, 1200),
  double textScale = 1,
}) async {
  _setSize(tester, size);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub(language)),
        authProvider.overrideWith(_SignedIn.new),
        reviewsProvider('product-1').overrideWith(
          (ref) async => const ReviewPageModel(
            items: [
              ReviewModel(
                id: 'r1',
                customerName: 'Ada Lovelace',
                rating: 5,
                title: 'Lovely mug',
                body: 'Holds a lot of coffee.',
                verifiedPurchase: true,
                createdAt: null,
                photos: [
                  ReviewPhotoModel(url: _pixel, thumbnailUrl: _pixel),
                  ReviewPhotoModel(url: _pixel, thumbnailUrl: _pixel),
                ],
              ),
            ],
            meta: PageMetaModel.empty,
            average: 5,
            count: 1,
          ),
        ),
        reviewEligibilityProvider('product-1').overrideWith(
          (ref) async => const ReviewEligibilityModel(eligible: true, reason: 'eligible'),
        ),
      ],
      child: _app(
        language: language,
        textScale: textScale,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProductReviewsSection(productId: 'product-1', onWriteReview: () {}),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _PickerFake implements ReviewPhotoPicker {
  @override
  Future<PickedReviewPhoto?> pick(BuildContext context) async =>
      (bytes: Uint8List.fromList([1, 2, 3]), name: 'mug.jpg');
}

class _UploadFake implements ImageUploadRepository {
  _UploadFake({this.failure});

  final String? failure;
  final productIds = <String>[];

  @override
  Future<UploadedImage> uploadReviewPhoto(
    String productId,
    Uint8List bytes,
    String fileName,
  ) async {
    if (failure case final code?) {
      final options = RequestOptions(path: '/products/$productId/reviews/photos');
      throw DioException(
        requestOptions: options,
        response: Response(requestOptions: options, statusCode: 413, data: {'code': code}),
      );
    }
    productIds.add(productId);
    final n = productIds.length;
    // The tests render the data-URL pixel; the URL is what the review keeps.
    return UploadedImage(url: '/media/review-$n.jpg', thumbnailUrl: _pixel, width: 1, height: 1);
  }

  @override
  Future<UploadedImage> uploadProductImage(Uint8List bytes, String fileName) =>
      throw UnimplementedError();

  @override
  Future<UploadedImage> uploadProfileImage(Uint8List bytes, String fileName) =>
      throw UnimplementedError();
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
