import 'dart:async';

import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/screens/chat_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';

void main() {
  test('a live change reads the newest page again', () async {
    final repository = FakeChatRepository(newest: [chatMessage('m1')]);
    addTearDown(repository.close);
    final container = ProviderContainer.test(
      overrides: [chatRepositoryProvider.overrideWithValue(repository)],
    );
    final thread = chatThreadProvider('c1');
    container.listen(thread, (_, _) {});
    await container.read(thread.future);
    expect(repository.changesListens, 1);
    final readsBefore = repository.messagesReads;

    repository
      ..newest = [...repository.newest, chatMessage('m2', side: ChatSide.seller, body: 'Hi!')]
      ..changesController.add(ChatStreamEvent.connected);
    await pumpEventQueue();
    expect(repository.messagesReads, readsBefore, reason: 'connecting alone reads nothing');

    repository.changesController.add(ChatStreamEvent.changed);
    await pumpEventQueue();
    expect(container.read(thread).value!.messages.map((m) => m.id), ['m1', 'm2']);
  });

  test('closing the chat stops listening', () async {
    final repository = FakeChatRepository(newest: [chatMessage('m1')]);
    addTearDown(repository.close);
    final container = ProviderContainer.test(
      overrides: [chatRepositoryProvider.overrideWithValue(repository)],
    );
    final thread = chatThreadProvider('c1');
    final subscription = container.listen(thread, (_, _) {});
    await container.read(thread.future);
    expect(repository.changesController.hasListener, isTrue);

    subscription.close();
    await container.pump();
    expect(repository.changesController.hasListener, isFalse);
  });

  testWidgets('a closed stream reconnects and catches up on what changed meanwhile', (
    tester,
  ) async {
    final repository = FakeChatRepository(newest: [chatMessage('m1')]);
    final container = ProviderContainer.test(
      overrides: [chatRepositoryProvider.overrideWithValue(repository)],
    );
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
    expect(repository.changesListens, 1);

    // The server ends the stream (it does every few minutes); a reply sent
    // meanwhile shows once the chat has reconnected.
    final ended = repository.changesController;
    repository
      ..changesController = StreamController<ChatStreamEvent>.broadcast()
      ..newest = [...repository.newest, chatMessage('m2', side: ChatSide.seller, body: 'Hi!')];
    await ended.close();
    await tester.pump();
    expect(find.text('Hi!'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(repository.changesListens, 2);
    expect(find.text('Hi!'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
