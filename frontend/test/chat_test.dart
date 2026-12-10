import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/screens/chat_screen.dart';
import 'package:ecommerce_frontend/features/chat/presentation/screens/conversations_screen.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:ecommerce_frontend/l10n/app_localizations_en.dart';
import 'package:ecommerce_frontend/l10n/app_localizations_th.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';

Widget _app(ProviderContainer container, Widget child) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

void main() {
  test('conversation and message JSON map to the models', () {
    final parsed = ConversationModel.fromJson({
      'id': 'c1',
      'customer_name': 'Ada',
      'seller_id': 's1',
      'shop_name': 'Lamp Shop',
      'last_message': 'Hi',
      'last_sender_side': 'seller',
      'last_message_at': '2026-12-10T02:00:00Z',
      'customer_unread': 2,
      'seller_unread': 0,
    });
    expect(parsed.counterpartName(ChatSide.customer), 'Lamp Shop');
    expect(parsed.counterpartName(ChatSide.seller), 'Ada');
    expect(parsed.unreadFor(ChatSide.customer), 2);
    expect(parsed.lastSenderSide, ChatSide.seller);

    final page = ChatMessagePage.fromJson({
      'items': [
        {
          'id': 'm1',
          'conversation_id': 'c1',
          'sender_side': 'customer',
          'body': 'Hi',
          'product_id': 'p1',
        },
        {
          'id': 'm2',
          'conversation_id': 'c1',
          'sender_side': 'seller',
          'body': 'Hello',
          'product_id': '',
        },
      ],
      'has_before': true,
    });
    expect(page.hasBefore, isTrue);
    expect(page.items.first.productId, 'p1');
    expect(page.items.last.productId, isNull);
    expect(page.items.last.senderSide, ChatSide.seller);
  });

  test('merging messages drops duplicates and keeps id order', () {
    final merged = mergeChatMessages(
      [chatMessage('a2'), chatMessage('a1')],
      [chatMessage('a3'), chatMessage('a2', body: 'edited copy')],
    );
    expect(merged.map((m) => m.id), ['a1', 'a2', 'a3']);
    expect(merged[1].body, 'edited copy');
  });

  test('a thread sends, polls new replies and pages back', () async {
    final repository = FakeChatRepository(
      newest: [chatMessage('m2'), chatMessage('m3', side: ChatSide.seller)],
      older: [chatMessage('m1')],
      newestHasBefore: true,
    );
    final container = ProviderContainer.test(
      overrides: [chatRepositoryProvider.overrideWithValue(repository)],
    );
    final thread = chatThreadProvider('c1');
    container.listen(thread, (_, _) {});
    expect((await container.read(thread.future)).messages, hasLength(2));

    expect(await container.read(thread.notifier).send('Thanks!'), isTrue);
    expect(repository.sent, ['Thanks!']);
    expect(container.read(thread).value!.messages.last.body, 'Thanks!');

    repository.newest = [...repository.newest, chatMessage('m4', body: 'You are welcome')];
    await container.read(thread.notifier).poll();
    expect(container.read(thread).value!.messages.map((m) => m.id), ['m2', 'm3', 'm4', 'm91']);

    await container.read(thread.notifier).loadOlder();
    final state = container.read(thread).value!;
    expect(state.messages.first.id, 'm1');
    expect(state.hasBefore, isFalse);
  });

  test('a failed send keeps the text unsent and reports the error once', () async {
    final repository = FakeChatRepository(newest: [chatMessage('m1')])
      ..failWith = Exception('offline');
    final container = ProviderContainer.test(
      overrides: [chatRepositoryProvider.overrideWithValue(repository)],
    );
    final thread = chatThreadProvider('c1');
    container.listen(thread, (_, _) {});
    await container.read(thread.future);

    expect(await container.read(thread.notifier).send('Hello?'), isFalse);
    final state = container.read(thread).value!;
    expect(state.sendErrorSerial, 1);
    expect(state.sending, isFalse);
    expect(state.messages, hasLength(1));
  });

  test('starting a chat sends the product and returns the conversation', () async {
    final repository = FakeChatRepository();
    final container = ProviderContainer.test(
      overrides: [chatRepositoryProvider.overrideWithValue(repository)],
    );
    final opened = await container
        .read(chatStartProvider.notifier)
        .start(sellerId: 's1', body: 'Is it white?', productId: 'p1');
    expect(opened?.id, 'c1');
    expect(repository.started.single, (sellerId: 's1', body: 'Is it white?', productId: 'p1'));

    repository.failWith = Exception('banned shop');
    expect(
        await container.read(chatStartProvider.notifier).start(sellerId: 's1', body: 'Hi'), isNull,);
    expect(container.read(chatStartProvider).errorSerial, 1);
  });

  testWidgets('the shop inbox shows the customer, the preview and unread count', (tester) async {
    final repository = FakeChatRepository(
      conversations: [conversation(sellerUnread: 3)],
    );
    final container = ProviderContainer.test(
      overrides: [chatRepositoryProvider.overrideWithValue(repository)],
    );
    await tester.pumpWidget(_app(container, const ConversationsScreen(seller: true)));
    await tester.pumpAndSettle();

    expect(repository.listedSide, ChatSide.seller);
    expect(find.text('Shop chats'), findsOneWidget);
    expect(find.text('Ada Customer'), findsOneWidget);
    expect(find.text('Is it in stock?'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    // ListTile merges its children's semantics into one label.
    expect(find.bySemanticsLabel(RegExp('3 unread messages')), findsOneWidget);
  });

  testWidgets("the customer's own last message is prefixed", (tester) async {
    final container = ProviderContainer.test(
      overrides: [
        chatRepositoryProvider
            .overrideWithValue(FakeChatRepository(conversations: [conversation()])),
      ],
    );
    await tester.pumpWidget(_app(container, const ConversationsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Lamp Shop'), findsOneWidget);
    expect(find.text('You: Is it in stock?'), findsOneWidget);
  });

  testWidgets('an empty inbox explains where chats start', (tester) async {
    final container = ProviderContainer.test(
      overrides: [chatRepositoryProvider.overrideWithValue(FakeChatRepository())],
    );
    await tester.pumpWidget(_app(container, const ConversationsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('No chats yet'), findsOneWidget);
    expect(find.text('Message a shop from any product page.'), findsOneWidget);
  });

  testWidgets('the chat screen shows both sides and sends from the composer', (tester) async {
    final repository = FakeChatRepository(
      newest: [
        chatMessage('m1', body: 'Is it white?', productId: 'p1'),
        chatMessage('m2', body: 'Yes, white and black.', side: ChatSide.seller),
      ],
    );
    final container = ProviderContainer.test(
      overrides: [chatRepositoryProvider.overrideWithValue(repository)],
    );
    await tester.pumpWidget(
      _app(container, const ChatScreen(conversationId: 'c1', title: 'Lamp Shop')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lamp Shop'), findsOneWidget);
    expect(find.text('About a product'), findsOneWidget);
    final mine = tester.widget<ChatBubble>(
      find.ancestor(
        of: find.text('Is it white?'),
        matching: find.byType(ChatBubble),
      ),
    );
    final theirs = tester.widget<ChatBubble>(
      find.ancestor(
        of: find.text('Yes, white and black.'),
        matching: find.byType(ChatBubble),
      ),
    );
    expect(mine.mine, isTrue);
    expect(theirs.mine, isFalse);

    await tester.enterText(find.byType(TextField), '  Great, ordering now  ');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(repository.sent, ['Great, ordering now']);
    expect(find.text('Great, ordering now'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);

    // Leaving the screen stops its poll timer.
    await tester.pumpWidget(const SizedBox());
  });

  test('chat notifications open the conversation with a localized title', () {
    final item = AppNotificationModel.fromJson({
      'id': 'n1',
      'type': 'chat_message',
      'title': 'New message from Ada Customer',
      'body': 'Is it in stock?',
      'data': {'conversation_id': 'c1', 'side': 'seller', 'from': 'Ada Customer'},
    });
    expect(item.conversationIdToOpen, 'c1');
    expect(item.productIdToOpen, isNull);
    expect(notificationText(AppLocalizationsTh(), item).$1, 'ข้อความใหม่จาก Ada Customer');
    expect(notificationText(AppLocalizationsEn(), item),
        ('New message from Ada Customer', 'Is it in stock?'),);
  });

  test('chat routes carry the side and the title in the location', () {
    expect(const ChatsRoute(seller: true).location, '/chats?seller=true');
    expect(
      const ChatRoute(id: 'c1', title: 'Lamp Shop').location,
      '/chats/c1?title=Lamp+Shop',
    );
  });
}
