import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers live-update requests like the API: a comment when connected, then
/// nothing until the client leaves.
Future<({Socket socket, StreamIterator<ChatStreamEvent> events})> _openChat() async {
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(server.close);
  final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
  addTearDown(dio.close);
  final events = StreamIterator(ChatRepositoryImpl(dio).changes('chat'));
  addTearDown(events.cancel);
  final accepted = server.first;
  final first = events.moveNext();
  final socket = await accepted;
  addTearDown(socket.destroy);
  socket.write(
    'HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\n'
    'Transfer-Encoding: chunked\r\n\r\nd\r\n: connected\n\n\r\n',
  );
  expect(await first, isTrue);
  expect(events.current, ChatStreamEvent.connected);
  return (socket: socket, events: events);
}

void main() {
  test('leaving a chat closes its live request at once', () async {
    final chat = await _openChat();
    final closed = Completer<void>();
    final incoming = chat.socket.listen(
      null,
      onDone: closed.complete,
      onError: (Object _) => closed.complete(),
    );
    addTearDown(incoming.cancel);
    await chat.events.cancel();
    await closed.future.timeout(const Duration(seconds: 2));
  });

  test('a connection that drops ends an open chat with an error', () async {
    final chat = await _openChat();
    chat.socket.destroy();
    await expectLater(chat.events.moveNext(), throwsA(isA<Object>()));
  });
}
