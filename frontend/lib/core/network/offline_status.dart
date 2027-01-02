import 'dart:async';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'offline_status.g.dart';

/// True while the API cannot be reached. Every request reports what it saw;
/// while offline a small request checks again every few seconds.
@Riverpod(keepAlive: true)
class Offline extends _$Offline {
  static const checkEvery = Duration(seconds: 10);

  /// Marks the check itself: it neither reads nor fills the kept answers.
  static const checkFlag = 'offlineCheck';

  Timer? _timer;
  bool _showedKeptAnswers = false;

  @override
  bool build() {
    ref.onDispose(() => _timer?.cancel());
    return false;
  }

  /// A request could not reach the API; [keptAnswer] when an older answer was
  /// shown instead.
  void lost({bool keptAnswer = false}) {
    _showedKeptAnswers |= keptAnswer;
    state = true;
    _timer ??= .periodic(checkEvery, (_) => unawaited(check()));
  }

  /// The API answered, whatever the answer was.
  void reached() {
    if (!state) return;
    _timer?.cancel();
    _timer = null;
    state = false;
    if (_showedKeptAnswers) ref.read(reconnectEpochProvider.notifier).advance();
    _showedKeptAnswers = false;
  }

  Future<void> check() async {
    try {
      await _askApi(ref.read(dioProvider));
    } on DioException catch (error) {
      // The interceptor already noted whether the API answered.
      debugPrint('Still offline: ${error.type}');
    }
  }
}

/// The smallest public request, only to see whether the API answers.
Future<void> _askApi(Dio dio) => dio.get<Object?>(
  '/products',
  queryParameters: {'limit': 1},
  options: Options(extra: {Offline.checkFlag: true}),
);

/// Changes when the app is back online after showing kept answers. Providers
/// of those pages watch it, so they load the current ones.
@Riverpod(keepAlive: true)
class ReconnectEpoch extends _$ReconnectEpoch {
  @override
  int build() => 0;

  void advance() => state++;
}
