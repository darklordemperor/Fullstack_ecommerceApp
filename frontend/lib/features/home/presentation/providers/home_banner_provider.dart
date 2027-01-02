import 'dart:async';
import 'dart:developer';

import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/home/data/repositories/home_banner_repository_impl.dart';
import 'package:ecommerce_frontend/features/home/domain/entities/home_banner.dart';
import 'package:ecommerce_frontend/features/home/domain/repositories/home_banner_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_banner_provider.g.dart';

@Riverpod(keepAlive: true)
HomeBannerRepository homeBannerRepository(Ref ref) =>
    HomeBannerRepositoryImpl(ref.watch(dioProvider));

Duration? _noRetry(int count, Object error) => null;

/// The home page's banners. Nothing waits for them, and the page shows none
/// when they do not load; pulling it to refresh asks again.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<List<HomeBanner>> homeBanners(Ref ref) {
  ref.watch(reconnectEpochProvider);
  return ref.watch(homeBannerRepositoryProvider).showing();
}

/// Tells the server how often banners are on screen and tapped. A banner counts
/// as shown once until the app starts again or another account signs in. Numbers
/// that cannot be sent are dropped: nothing waits for them.
@Riverpod(keepAlive: true)
class BannerViews extends _$BannerViews {
  static const sendAfter = Duration(seconds: 2);

  final Set<String> _seen = {};
  final Set<String> _waiting = {};
  Timer? _timer;

  @override
  void build() {
    ref
      ..watch(sessionEpochProvider)
      ..onDispose(() => _timer?.cancel());
    _seen.clear();
    _waiting.clear();
  }

  void shown(Iterable<HomeBanner> banners) {
    for (final HomeBanner(:id) in banners) {
      if (id.isNotEmpty && _seen.add(id)) _waiting.add(id);
    }
    if (_waiting.isEmpty || (_timer?.isActive ?? false)) return;
    _timer = Timer(sendAfter, () {
      final shown = {..._waiting};
      _waiting.clear();
      unawaited(_send(shown: shown));
    });
  }

  void tapped(HomeBanner banner) {
    if (banner.id.isNotEmpty) unawaited(_send(tapped: {banner.id}));
  }

  Future<void> _send({Set<String> shown = const {}, Set<String> tapped = const {}}) async {
    try {
      await ref.read(homeBannerRepositoryProvider).count(shown: shown, tapped: tapped);
    } on Exception catch (error) {
      log('Banner views were not counted: $error', name: 'home');
    }
  }
}
