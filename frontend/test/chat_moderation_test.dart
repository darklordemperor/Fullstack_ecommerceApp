import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/reported_content.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/screens/chat_screen.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/content_report_repository.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/content_report_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';

class _RecordingReports implements ContentReportRepository {
  final sent = <String>[];

  @override
  Future<void> report({
    required ContentReportTarget target,
    required String targetId,
    required ContentReportDraft draft,
  }) async {
    sent.add('${target.apiValue} $targetId ${draft.reason.apiValue}');
  }
}

ProviderContainer _container(FakeChatRepository chats, {_RecordingReports? reports}) =>
    ProviderContainer.test(
      overrides: [
        chatRepositoryProvider.overrideWithValue(chats),
        contentReportRepositoryProvider.overrideWithValue(reports ?? _RecordingReports()),
      ],
    );

Future<void> _pumpChat(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChatScreen(conversationId: 'c1', title: 'Lamp Shop'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('blocking and unblocking update the open thread', () async {
    final repository = FakeChatRepository(newest: [chatMessage('m1')]);
    final container = _container(repository);
    final thread = chatThreadProvider('c1');
    container.listen(thread, (_, _) {});
    await container.read(thread.future);

    expect(await container.read(thread.notifier).setBlocked(blocked: true), isTrue);
    expect(container.read(thread).value!.blockedBy, ChatSide.customer);
    expect(await container.read(thread.notifier).setBlocked(blocked: false), isTrue);
    expect(container.read(thread).value!.blockedBy, isNull);
  });

  test('a send refused by a fresh block shows the block', () async {
    final repository = FakeChatRepository(newest: [chatMessage('m1')]);
    final container = _container(repository);
    final thread = chatThreadProvider('c1');
    container.listen(thread, (_, _) {});
    await container.read(thread.future);

    repository
      ..blockedBy = ChatSide.seller
      ..failWith = Exception('chat_blocked');
    expect(await container.read(thread.notifier).send('Still there?'), isFalse);
    final state = container.read(thread).value!;
    expect(state.blockedBy, ChatSide.seller);
    expect(state.sendErrorSerial, 1);
  });

  testWidgets('a chat the shop blocked replaces the composer and offers no unblock', (
    tester,
  ) async {
    final repository = FakeChatRepository(newest: [chatMessage('m1')])..blockedBy = ChatSide.seller;
    await _pumpChat(tester, _container(repository));

    expect(find.byKey(AppWidgetKeys.chatBlockedBanner), findsOneWidget);
    expect(find.text("This chat was blocked. You can't send messages here."), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.chatComposerField), findsNothing);
    expect(find.byKey(AppWidgetKeys.chatMenuButton), findsNothing);
    expect(find.byKey(AppWidgetKeys.chatUnblockButton), findsNothing);
  });

  testWidgets('blocking from the menu asks first, then the blocker can unblock', (tester) async {
    final repository = FakeChatRepository(newest: [chatMessage('m1', side: ChatSide.seller)]);
    await _pumpChat(tester, _container(repository));

    await tester.tap(find.byKey(AppWidgetKeys.chatMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AppWidgetKeys.chatBlockMenuItem));
    await tester.pumpAndSettle();
    expect(find.text('Block this chat?'), findsOneWidget);
    await tester.tap(find.byKey(AppWidgetKeys.chatBlockConfirmButton));
    await tester.pumpAndSettle();

    expect(repository.blockedBy, ChatSide.customer);
    expect(find.text('You blocked this chat. Unblock it to send messages.'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.chatComposerField), findsNothing);

    await tester.tap(find.byKey(AppWidgetKeys.chatUnblockButton));
    await tester.pumpAndSettle();
    expect(repository.blockedBy, isNull);
    expect(find.byKey(AppWidgetKeys.chatComposerField), findsOneWidget);
  });

  testWidgets("the other side's message is reported with a long press", (tester) async {
    final semantics = tester.ensureSemantics();
    final reports = _RecordingReports();
    final repository = FakeChatRepository(
      newest: [
        chatMessage('m1', side: ChatSide.seller, body: 'Call 080-000-0000'),
        const ChatMessageModel(
          id: 'm2',
          conversationId: 'c1',
          senderSide: ChatSide.seller,
          body: '',
          productId: null,
          createdAt: null,
          removed: true,
        ),
        chatMessage('m3', body: 'My own message'),
      ],
    );
    await _pumpChat(tester, _container(repository, reports: reports));

    expect(find.text('This message was removed by our team.'), findsOneWidget);
    // Screen readers announce the report as the message's long-press action.
    expect(
      tester.getSemantics(find.text('Call 080-000-0000')),
      isSemantics(hasLongPressAction: true, onLongPressHint: 'Report message'),
    );

    // Neither the user's own message nor a removed one can be reported.
    await tester.longPress(find.text('My own message'));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('This message was removed by our team.'));
    await tester.pumpAndSettle();
    expect(find.text('Report this message'), findsNothing);

    await tester.longPress(find.text('Call 080-000-0000'));
    await tester.pumpAndSettle();
    expect(find.text('Report this message'), findsOneWidget);
    await tester.tap(find.byKey(AppWidgetKeys.reportReason('spam')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AppWidgetKeys.reportSubmit));
    await tester.pumpAndSettle();

    expect(reports.sent, ['chat_message m1 spam']);
    expect(find.text('Thanks. Our team will review it.'), findsOneWidget);
    semantics.dispose();
  });

  test('a removed chat message notice opens the chat on the author side', () {
    const removed = AppNotificationModel(
      id: 'n1',
      type: 'content_removed',
      title: 'A chat message of yours was removed',
      body: 'In your chat with Ada, removed for spam.',
      data: {
        'conversation_id': 'c1',
        'side': 'seller',
        'reason': 'spam',
        'removed': 'chat_message',
        'target_type': 'chat_message',
      },
      readAt: null,
      createdAt: null,
    );
    expect(removed.productIdToOpen, isNull);
    expect(removed.conversationIdToOpen, 'c1');
    expect(notificationText(lookupAppLocalizations(const Locale('en')), removed), (
      'A chat message of yours was removed',
      'Removed for: Spam or advertising. Tap to open the chat.',
    ));
    expect(
      notificationText(lookupAppLocalizations(const Locale('th')), removed).$1,
      'ข้อความแชทของคุณถูกลบ',
    );
  });

  test('the admin queue reads chat message reports', () {
    final row = ReportedContentModel.fromJson({
      'target_type': 'chat_message',
      'target_id': 'm1',
      'conversation_id': 'c1',
      'text': 'Call 080-000-0000',
      'reasons': {'spam': 1},
      'report_count': 1,
    });
    expect(row.target, ContentReportTarget.chatMessage);
    expect(row.text, 'Call 080-000-0000');
    expect(row.topReason, ContentReportReason.spam);
  });
}
