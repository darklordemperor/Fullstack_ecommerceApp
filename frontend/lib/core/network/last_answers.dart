import 'package:ecommerce_frontend/core/network/offline_cache.dart';
import 'package:ecommerce_frontend/core/network/offline_interceptor.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'last_answers.g.dart';

/// The answers kept for reading offline, for the page the app opens with: it
/// shows the last one while the new one is on its way.
class LastAnswers {
  const LastAnswers(this._cache);

  final OfflineCache _cache;

  /// The last answer to a GET of [path] with [query], read from its `data` by
  /// [fromJson]; null when none is kept.
  Future<T?> read<T extends Object>(
    String path,
    T Function(Map<String, dynamic> json) fromJson, {
    Map<String, Object?> query = const {},
  }) async => switch (await _cache.read(OfflineInterceptor.keyOf(path, query))) {
    {'data': final Map<String, dynamic> data} => fromJson(data),
    _ => null,
  };
}

@Riverpod(keepAlive: true)
LastAnswers lastAnswers(Ref ref) => LastAnswers(ref.read(offlineCacheProvider));
