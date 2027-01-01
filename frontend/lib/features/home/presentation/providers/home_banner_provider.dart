import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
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
