import 'dart:typed_data';

import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/screens/chat_screen.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/review_photo_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';
import 'helpers/settle.dart';

class _PickerFake implements ReviewPhotoPicker {
  @override
  Future<PickedReviewPhoto?> pick(BuildContext context) async =>
      (bytes: Uint8List.fromList([1, 2, 3]), name: 'lamp.jpg');
}

ProviderContainer _container(FakeChatRepository chats) => .test(
  overrides: [
    chatRepositoryProvider.overrideWithValue(chats),
    reviewPhotoPickerProvider.overrideWithValue(_PickerFake()),
  ],
);

Future<void> _pump(WidgetTester tester, ProviderContainer container) async {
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
  await tester.pumpUntilSettled();
}

void main() {
  testWidgets('a photo is shown before it is sent with the written text', (tester) async {
    final chats = FakeChatRepository(newest: [chatMessage('m1')]);
    await _pump(tester, _container(chats));
    await tester.enterText(find.byKey(AppWidgetKeys.chatComposerField), ' It broke ');

    await tester.tap(find.byKey(AppWidgetKeys.chatPhotoButton));
    await tester.pumpUntilSettled();
    expect(find.text('Send this photo?'), findsOneWidget);
    expect(chats.sentPhotos, isEmpty);

    await tester.tap(find.byKey(AppWidgetKeys.chatPhotoSendButton));
    await tester.pumpUntilSettled();
    expect(chats.sentPhotos, [(fileName: 'lamp.jpg', body: 'It broke')]);
    expect(find.byKey(AppWidgetKeys.chatPhotoThumbnail), findsOneWidget);
    final composer = tester.widget<TextField>(find.byKey(AppWidgetKeys.chatComposerField));
    expect(composer.controller?.text, isEmpty);

    // A screen reader's tap reaches the photo too.
    tester.semantics.tap(find.semantics.byLabel('Photo'));
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.reviewPhotoViewer), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('cancelling the preview sends nothing and keeps the text', (tester) async {
    final chats = FakeChatRepository(newest: [chatMessage('m1')]);
    await _pump(tester, _container(chats));
    await tester.enterText(find.byKey(AppWidgetKeys.chatComposerField), 'Wait');
    await tester.tap(find.byKey(AppWidgetKeys.chatPhotoButton));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Cancel'));
    await tester.pumpUntilSettled();
    expect(chats.sentPhotos, isEmpty);
    expect(find.text('Wait'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test('a message and an inbox row read their photo', () {
    final message = ChatMessageModel.fromJson(const {
      'id': 'm1',
      'sender_side': 'seller',
      'body': '',
      'photo': {'url': '/media/a.jpg', 'thumbnail_url': '/media/a-thumb.jpg'},
    });
    expect(message.photoUrl, '/media/a.jpg');
    expect(message.photoThumbnailUrl, '/media/a-thumb.jpg');
    expect(ConversationModel.fromJson(const {'id': 'c1', 'last_photo': true}).lastPhoto, isTrue);
  });
}
