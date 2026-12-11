import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_question_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_question_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_question_widgets.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_dashboard_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/product_question_fakes.dart';
import 'helpers/settle.dart';

const _answered = ProductQuestionModel(
  id: 'q1',
  productId: 'p1',
  productName: 'Headphones',
  customerName: 'Ada',
  question: 'Do the cushions come off?',
  answer: 'Yes, they clip off.',
  answeredAt: null,
  createdAt: null,
);
const _open = ProductQuestionModel(
  id: 'q2',
  productId: 'p1',
  productName: 'Headphones',
  customerName: 'Grace',
  question: 'Can I use them on a plane?',
  answer: null,
  answeredAt: null,
  createdAt: null,
);

Widget _app(ProviderContainer container, Widget child) => UncontrolledProviderScope(
  container: container,
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

void main() {
  test('asking adds a question and refreshes the product list', () async {
    final repository = FakeProductQuestionRepository();
    final container = ProviderContainer.test(
      overrides: [productQuestionRepositoryProvider.overrideWithValue(repository)],
    );
    final list = productQuestionsProvider('p1');
    container.listen(list, (_, _) {});
    expect((await container.read(list.future)).items, isEmpty);

    await container.read(productQuestionMutationProvider.notifier).ask('p1', 'Is it waterproof?');

    expect((await container.read(list.future)).items.single.question, 'Is it waterproof?');
    expect(container.read(productQuestionMutationProvider).askedSerial, 1);
  });

  testWidgets('the product section shows answers and unanswered questions', (tester) async {
    var askRequests = 0;
    final container = ProviderContainer.test(
      overrides: [
        productQuestionRepositoryProvider.overrideWithValue(
          FakeProductQuestionRepository([_answered, _open]),
        ),
      ],
    );
    await tester.pumpWidget(
      _app(container, ProductQuestionsSection(productId: 'p1', onAskQuestion: () => askRequests++)),
    );
    await tester.pumpUntilSettled();

    expect(find.text('Do the cushions come off?'), findsOneWidget);
    expect(find.text('Yes, they clip off.'), findsOneWidget);
    expect(find.text('Waiting for the seller to answer'), findsOneWidget);
    expect(find.text('Asked by Grace'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.productAskQuestionButton));
    expect(askRequests, 1);
  });

  testWidgets('the product section invites the first question', (tester) async {
    final container = ProviderContainer.test(
      overrides: [
        productQuestionRepositoryProvider.overrideWithValue(FakeProductQuestionRepository()),
      ],
    );
    await tester.pumpWidget(
      _app(container, ProductQuestionsSection(productId: 'p1', onAskQuestion: () {})),
    );
    await tester.pumpUntilSettled();

    expect(
      find.text('No questions yet. Ask the seller anything about this product.'),
      findsOneWidget,
    );
  });

  testWidgets('the text dialog checks the length before returning the text', (tester) async {
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showDialog<String>(
              context: context,
              builder: (_) => const ProductTextEntryDialog(
                title: 'Ask a question',
                label: 'Your question',
                minLength: 10,
                maxLength: 500,
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpUntilSettled();

    await tester.enterText(find.byKey(AppWidgetKeys.productTextEntryField), 'Size?');
    await tester.tap(find.byKey(AppWidgetKeys.productTextEntrySubmit));
    await tester.pumpUntilSettled();
    expect(
      find.text('Questions need 10 to 500 characters and answers 2 to 1,000.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(AppWidgetKeys.productTextEntryField),
      '  Does it come in blue?  ',
    );
    await tester.tap(find.byKey(AppWidgetKeys.productTextEntrySubmit));
    await tester.pumpUntilSettled();
    expect(result, 'Does it come in blue?');
  });

  testWidgets('a seller answers a question from the Questions tab', (tester) async {
    final repository = FakeProductQuestionRepository([_open]);
    final container = ProviderContainer.test(
      overrides: [productQuestionRepositoryProvider.overrideWithValue(repository)],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SellerQuestionsTab()),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    expect(find.text('Headphones'), findsOneWidget);
    expect(find.text('Answer'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.sellerAnswerQuestionButton));
    await tester.pumpUntilSettled();
    await tester.enterText(
      find.byKey(AppWidgetKeys.productTextEntryField),
      'Yes, with the included cable.',
    );
    await tester.tap(find.byKey(AppWidgetKeys.productTextEntrySubmit));
    await tester.pumpUntilSettled();

    expect(repository.items.single.answer, 'Yes, with the included cable.');
    expect(find.text('Yes, with the included cable.'), findsOneWidget);
    expect(find.text('Edit answer'), findsOneWidget);
    expect(container.read(productQuestionMutationProvider).answeredSerial, 1);
  });
}
