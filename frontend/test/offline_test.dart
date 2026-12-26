import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/offline_cache.dart';
import 'package:ecommerce_frontend/core/network/offline_interceptor.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/network/offline_store.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/offline_banner.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _order = '/orders/0123456789abcdef01234567';

class _MemoryStore implements OfflineStore {
  String? text;

  @override
  Future<String?> read() async => text;

  @override
  Future<void> write(String text) async => this.text = text;

  @override
  Future<void> delete() async => text = null;
}

/// Answers every request with [body], or fails to connect while [down].
class _Server implements HttpClientAdapter {
  bool down = false;
  Object body = {'data': 'first'};

  /// The version of [body]; a request that names it is answered without it.
  String? etag;
  final List<Object?> asked = [];

  /// Holds the answers back until it completes.
  Future<void> hold = .value();

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? _, Future<void>? _) async {
    if (down) throw DioException.connectionError(requestOptions: options, reason: 'no network');
    await hold;
    asked.add(options.headers['If-None-Match']);
    if (etag != null && asked.last == etag) return .fromString('', 304);
    return .fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        'etag': ?switch (etag) {
          final etag? => [etag],
          null => null,
        },
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Fixture {
  _Fixture({_MemoryStore? store}) : store = store ?? _MemoryStore() {
    dio
      ..httpClientAdapter = server
      ..interceptors.add(
        OfflineInterceptor(
          cache: cache,
          onLost: ({keptAnswer = false}) => seen.add(keptAnswer ? 'kept' : 'lost'),
          onReached: () => seen.add('reached'),
          ignoredFlags: const {'retry'},
          checkFlag: Offline.checkFlag,
        ),
      );
  }

  final _MemoryStore store;
  final server = _Server();
  final seen = <String>[];
  late final cache = OfflineCache(store);
  final dio = Dio(
    BaseOptions(baseUrl: 'http://shop.test', validateStatus: OfflineInterceptor.isAnswer),
  );
}

void main() {
  test('a page loaded before is shown again without a connection, also after a restart', () async {
    final first = _Fixture();
    await first.dio.get<Object?>(_order);
    await pumpEventQueue();

    final restarted = _Fixture(store: first.store)..server.down = true;
    final answer = await restarted.dio.get<Object?>(_order);
    expect(answer.data, {'data': 'first'});
    expect(restarted.seen, ['kept']);
  });

  test('an unchanged answer is confirmed, not sent again', () async {
    final fixture = _Fixture();
    fixture.server.etag = '"v1"';
    await fixture.dio.get<Object?>(_order);
    await pumpEventQueue();

    final again = await fixture.dio.get<Object?>(_order);
    expect(fixture.server.asked, [null, '"v1"']);
    expect(again.statusCode, 200);
    expect(again.data, {'data': 'first'});

    fixture.server
      ..body = {'data': 'second'}
      ..etag = '"v2"';
    final changed = await fixture.dio.get<Object?>(_order);
    expect(changed.data, {'data': 'second'});
    // Another query is another answer.
    await fixture.dio.get<Object?>(_order, queryParameters: {'page': 2});
    expect(fixture.server.asked.last, isNull);
  });

  test('other pages, other queries and writes still fail without a connection', () async {
    final fixture = _Fixture();
    await fixture.dio.get<Object?>('/products', queryParameters: {'page': 1});
    await fixture.dio.get<Object?>('/seller/payouts');
    await fixture.dio.post<Object?>('/orders');
    await pumpEventQueue();
    fixture.server.down = true;

    Future<void> fails(Future<Object?> request) =>
        expectLater(request, throwsA(isA<DioException>()));
    await fails(fixture.dio.get<Object?>('/products', queryParameters: {'page': 2}));
    await fails(fixture.dio.get<Object?>('/seller/payouts'));
    await fails(fixture.dio.post<Object?>('/orders'));
    expect(fixture.seen.sublist(3), ['lost', 'lost', 'lost']);
  });

  test('signing out forgets the pages, also one still on its way', () async {
    final fixture = _Fixture();
    await fixture.dio.get<Object?>(_order);
    await pumpEventQueue();
    final answer = Completer<void>();
    fixture.server.hold = answer.future;
    final onItsWay = fixture.dio.get<Object?>('/orders');
    await pumpEventQueue();
    await fixture.cache.clear();
    answer.complete();
    await onItsWay;
    await pumpEventQueue();

    expect(fixture.store.text, isNull);
    expect(await fixture.cache.read('$_order?'), isNull);
    expect(await fixture.cache.read('/orders?'), isNull);
  });

  test('signing in keeps the user the login returned', () async {
    final fixture = _Fixture()
      ..server.body = {
        'data': {
          'token': 'word-like-token',
          'user': {'id': 'u1'},
        },
      };
    await fixture.dio.post<Object?>('/auth/login');
    await pumpEventQueue();
    fixture.server.down = true;
    final me = await fixture.dio.get<Object?>('/users/me');
    expect(me.data, {
      'data': {'id': 'u1'},
    });
    expect(fixture.store.text, isNot(contains('word-like-token')));
  });

  test('the oldest pages go first when there are too many', () async {
    final cache = OfflineCache(_MemoryStore(), maxEntries: 2);
    for (final key in ['a', 'b', 'a', 'c']) {
      await cache.keep(key, '$key${key == 'a' ? identityHashCode(Object()) : ''}', session: 0);
    }
    expect(await cache.read('b'), isNull);
    expect(await cache.read('a'), isNotNull);
    expect(await cache.read('c'), 'c');
  });

  test('only a missing answer counts as unreachable', () {
    final request = RequestOptions(path: '/users/me');
    DioException answered(int status) => .badResponse(
      statusCode: status,
      requestOptions: request,
      response: Response(requestOptions: request, statusCode: status),
    );
    expect(
      isApiUnreachable(DioException.connectionError(requestOptions: request, reason: 'down')),
      isTrue,
    );
    expect(isApiUnreachable(answered(503)), isTrue);
    expect(isApiUnreachable(answered(401)), isFalse);
  });

  testWidgets('large text keeps the note low, with the button below it', (tester) async {
    final container = ProviderContainer.test();
    container.read(offlineProvider.notifier).lost();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: 2,
            child: OfflineBanner(child: child!),
          ),
          home: const Scaffold(),
        ),
      ),
    );
    await tester.pump();
    final note = tester.getRect(find.textContaining('No connection'));
    final button = tester.getRect(find.byKey(AppWidgetKeys.offlineCheckButton));
    expect(button.top, greaterThanOrEqualTo(note.bottom));
    container.read(offlineProvider.notifier).reached();
  });

  testWidgets('the note appears while offline and pages reload afterwards', (tester) async {
    final container = ProviderContainer.test();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, child) => OfflineBanner(child: child!),
          home: const Scaffold(body: TextField()),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'half written');
    expect(find.byKey(AppWidgetKeys.offlineBanner), findsNothing);

    final offline = container.read(offlineProvider.notifier)..lost(keptAnswer: true);
    await tester.pump();
    expect(find.byKey(AppWidgetKeys.offlineBanner), findsOneWidget);
    expect(find.text('half written'), findsOneWidget);
    expect(container.read(reconnectEpochProvider), 0);

    offline.reached();
    await tester.pump();
    expect(find.byKey(AppWidgetKeys.offlineBanner), findsNothing);
    expect(container.read(reconnectEpochProvider), 1);
    expect(find.text('half written'), findsOneWidget);
  });
}
