import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/chat/domain/repositories/quick_reply_repository.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/quick_reply_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/screens/chat_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';
import 'helpers/settle.dart';

class _FakeQuickReplies implements QuickReplyRepository {
  _FakeQuickReplies([this.saved = const []]);

  List<String> saved;
  Exception? failure;

  @override
  Future<List<String>> replies() async => saved;

  @override
  Future<List<String>> save(List<String> replies) async {
    if (failure case final error?) throw error;
    return saved = replies;
  }
}

void main() {
  Future<void> pumpChat(
    WidgetTester tester,
    _FakeQuickReplies replies, {
    bool seller = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(FakeChatRepository(newest: [chatMessage('m1')])),
          quickReplyRepositoryProvider.overrideWithValue(replies),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ChatScreen(conversationId: 'c1', title: 'Ada', seller: seller),
        ),
      ),
    );
    await tester.pumpUntilSettled();
  }

  String composed(WidgetTester tester) =>
      tester.widget<TextField>(find.byKey(AppWidgetKeys.chatComposerField)).controller!.text;

  testWidgets('a tap puts a saved reply after what is already written', (tester) async {
    await pumpChat(tester, _FakeQuickReplies(['Yes, in stock.', 'We ship today.']));
    await tester.enterText(find.byKey(AppWidgetKeys.chatComposerField), 'Hello! ');
    await tester.tap(find.byKey(AppWidgetKeys.chatQuickReplies));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Yes, in stock.'));
    await tester.pumpUntilSettled();
    expect(composed(tester), 'Hello! Yes, in stock.');
    expect(find.text('We ship today.'), findsNothing);
  });

  testWidgets('a shop adds, edits and deletes replies', (tester) async {
    final replies = _FakeQuickReplies();
    await pumpChat(tester, replies);
    await tester.tap(find.byKey(AppWidgetKeys.chatQuickReplies));
    await tester.pumpUntilSettled();
    expect(find.textContaining('Save short answers'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.quickReplyAdd));
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.productTextEntrySubmit));
    await tester.pumpUntilSettled();
    expect(find.text('Write the reply first.'), findsOneWidget);
    await tester.enterText(find.byKey(AppWidgetKeys.productTextEntryField), 'Thank you!');
    await tester.tap(find.byKey(AppWidgetKeys.productTextEntrySubmit));
    await tester.pumpUntilSettled();
    expect(replies.saved, ['Thank you!']);

    await tester.tap(find.byTooltip('Edit or delete'));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Edit'));
    await tester.pumpUntilSettled();
    await tester.enterText(find.byKey(AppWidgetKeys.productTextEntryField), 'Thanks a lot!');
    await tester.tap(find.byKey(AppWidgetKeys.productTextEntrySubmit));
    await tester.pumpUntilSettled();
    expect(replies.saved, ['Thanks a lot!']);

    replies.failure = Exception('down');
    await tester.tap(find.byTooltip('Edit or delete'));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Delete'));
    await tester.pumpUntilSettled();
    expect(find.text('Thanks a lot!'), findsOneWidget);
    expect(find.textContaining('Something went wrong'), findsOneWidget);

    replies.failure = null;
    await tester.tap(find.byTooltip('Edit or delete'));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Delete'));
    await tester.pumpUntilSettled();
    expect(replies.saved, isEmpty);
  });

  testWidgets('customers have no quick replies', (tester) async {
    await pumpChat(tester, _FakeQuickReplies(['Yes']), seller: false);
    expect(find.byKey(AppWidgetKeys.chatQuickReplies), findsNothing);
  });
}
