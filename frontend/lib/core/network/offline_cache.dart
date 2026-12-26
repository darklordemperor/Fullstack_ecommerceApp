import 'dart:convert';

import 'package:ecommerce_frontend/core/network/offline_store.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'offline_cache.g.dart';

/// The last answers of the pages that stay readable without a connection.
/// The oldest go first when there are too many. They belong to the signed-in
/// account, so [clear] runs whenever that account signs out.
class OfflineCache {
  OfflineCache(this._store, {this.maxEntries = 60, this.maxCharacters = 3000000});

  final OfflineStore _store;
  final int maxEntries;
  final int maxCharacters;

  /// JSON text of `[etag, answer]` by request, oldest first; filled from the
  /// store on first use. Older app versions kept the answer alone.
  Map<String, String> _answers = {};
  bool _loaded = false;
  Future<void> _queue = .value();
  int _session = 0;

  /// Changes on every [clear]: an answer requested before it is not kept.
  int get session => _session;

  Future<Object?> read(String key) async => (await readTagged(key))?.answer;

  /// The answer with the version the server gave it, if any.
  Future<({String? etag, Object? answer})?> readTagged(String key) async {
    final answers = await _load();
    final text = answers[key];
    if (text == null) return null;
    return switch (jsonDecode(text)) {
      [final String? etag, final answer] => (etag: etag, answer: answer),
      final answer => (etag: null, answer: answer),
    };
  }

  Future<void> keep(String key, Object? answer, {required int session, String? etag}) async {
    if (session != _session) return;
    final text = jsonEncode([etag, answer]);
    if (text.length > maxCharacters) return;
    final answers = await _load();
    if (session != _session || answers[key] == text) return;
    answers
      ..remove(key)
      ..[key] = text;
    int characters = answers.values.fold(0, (total, value) => total + value.length);
    for (final oldest in answers.keys.toList(growable: false)) {
      if (answers.length <= maxEntries && characters <= maxCharacters) break;
      characters -= answers.remove(oldest)?.length ?? 0;
    }
    await _enqueue(() async {
      if (session == _session) await _store.write(jsonEncode(answers));
    });
  }

  Future<void> clear() {
    _session++;
    _answers = {};
    _loaded = true;
    return _enqueue(_store.delete);
  }

  Future<Map<String, String>> _load() async {
    if (_loaded) return _answers;
    Map<String, String> stored = {};
    try {
      final text = await _store.read();
      if (text != null) stored = .from(jsonDecode(text) as Map);
    } catch (error) {
      // A damaged or unavailable file only means nothing is kept.
      debugPrint('Offline answers not read: $error');
    }
    // Another caller may have loaded or cleared them meanwhile.
    if (!_loaded) {
      _answers = stored;
      _loaded = true;
    }
    return _answers;
  }

  /// One file operation at a time, in order.
  Future<void> _enqueue(AsyncCallback action) => _queue = _after(_queue, action);

  Future<void> _after(Future<void> previous, AsyncCallback action) async {
    await previous;
    try {
      await action();
    } catch (error) {
      debugPrint('Offline answers not stored: $error');
    }
  }
}

@Riverpod(keepAlive: true)
OfflineCache offlineCache(Ref ref) => OfflineCache(const FileOfflineStore());
