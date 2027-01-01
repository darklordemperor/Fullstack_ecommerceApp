import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_auto_reply.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/domain/repositories/chat_auto_reply_repository.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_auto_reply_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/screens/chat_screen.dart';
import 'package:ecommerce_frontend/features/chat/presentation/screens/conversations_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';
import 'helpers/settle.dart';

class _FakeAutoReply implements ChatAutoReplyRepository {
  ChatAutoReplyModel saved = .fromJson(const {});
  Exception? failure;

  @override
  Future<ChatAutoReplyModel> read() async => saved;

  @override
  Future<ChatAutoReplyModel> save(ChatAutoReplyModel reply) async {
    if (failure case final error?) throw error;
    return saved = reply;
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  _FakeAutoReply? replies,
  FakeChatRepository? chats,
  Locale? locale,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        chatRepositoryProvider.overrideWithValue(chats ?? FakeChatRepository()),
        chatAutoReplyRepositoryProvider.overrideWithValue(replies ?? _FakeAutoReply()),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

void main() {
  testWidgets('a shop switches its automatic answer on', (tester) async {
    final replies = _FakeAutoReply();
    await _pump(tester, const ConversationsScreen(seller: true), replies: replies);
    await tester.tap(find.byKey(AppWidgetKeys.chatAutoReplyOpen));
    await tester.pumpUntilSettled();
    expect(find.text('Opens 09:00'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.chatAutoReplySwitch));
    await tester.pump();
    await tester.tap(find.byKey(AppWidgetKeys.chatAutoReplySave));
    await tester.pumpUntilSettled();
    expect(find.text('Write the answer first.'), findsOneWidget);
    expect(replies.saved.enabled, isFalse);

    await tester.enterText(find.byKey(AppWidgetKeys.chatAutoReplyText), ' Back at nine. ');
    replies.failure = Exception('offline');
    await tester.tap(find.byKey(AppWidgetKeys.chatAutoReplySave));
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.chatAutoReplySave), findsOneWidget);

    replies.failure = null;
    await tester.tap(find.byKey(AppWidgetKeys.chatAutoReplySave));
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.chatAutoReplySave), findsNothing);
    expect(replies.saved.toJson(), {
      'enabled': true,
      'text': 'Back at nine.',
      'opens': '09:00',
      'closes': '18:00',
    });
  });

  testWidgets('hours that end before they begin are refused, in Thai at 200% text', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final replies = _FakeAutoReply()
      ..saved = const ChatAutoReplyModel(
        enabled: true,
        text: 'ร้านปิดแล้ว',
        opens: '18:00',
        closes: '09:00',
      );
    await _pump(
      tester,
      const ConversationsScreen(seller: true),
      replies: replies,
      locale: const Locale('th'),
    );
    await tester.tap(find.byKey(AppWidgetKeys.chatAutoReplyOpen));
    await tester.pumpUntilSettled();
    await tester.ensureVisible(find.byKey(AppWidgetKeys.chatAutoReplySave));
    await tester.tap(find.byKey(AppWidgetKeys.chatAutoReplySave));
    await tester.pumpUntilSettled();
    expect(find.text('เวลาปิดต้องช้ากว่าเวลาเปิด'), findsOneWidget);
  });

  testWidgets('customers have no such button', (tester) async {
    await _pump(tester, const ConversationsScreen());
    expect(find.byKey(AppWidgetKeys.chatAutoReplyOpen), findsNothing);
  });

  testWidgets('customers see which answer was automatic', (tester) async {
    final answer = ChatMessageModel.fromJson(const {
      'id': 'm1',
      'sender_side': 'seller',
      'body': 'Back at nine.',
      'automatic': true,
    });
    await _pump(
      tester,
      const ChatScreen(conversationId: 'c1', title: 'Shop'),
      chats: FakeChatRepository(newest: [answer]),
    );
    expect(find.text('Automatic answer'), findsOneWidget);
  });
}
