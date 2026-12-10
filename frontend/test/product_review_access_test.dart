import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/screens/product_detail_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('locks review form when no delivered purchase exists', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var openedReviewForm = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          reviewsProvider('product-1').overrideWith(
            (ref) async => const ReviewPageModel(
              items: [],
              meta: PageMetaModel.empty,
              average: 0,
              count: 0,
            ),
          ),
          reviewEligibilityProvider('product-1').overrideWith(
            (ref) async => const ReviewEligibilityModel(
              eligible: false,
              reason: 'delivered_purchase_required',
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ProductReviewsSection(
              productId: 'product-1',
              onWriteReview: () => openedReviewForm = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Delivered orders only'), findsOneWidget);
    expect(
      find.textContaining('after an order containing it is marked delivered'),
      findsOneWidget,
    );
    expect(find.text('Write review'), findsNothing);

    await tester.tap(find.text('Delivered orders only'));
    expect(openedReviewForm, isFalse);
  });
}

class _AuthenticatedAuthNotifier extends Auth {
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
