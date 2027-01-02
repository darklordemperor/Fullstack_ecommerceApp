import 'package:ecommerce_frontend/features/home/domain/entities/home_banner.dart';

/// The banners that run now.
abstract interface class HomeBannerRepository {
  Future<List<HomeBanner>> showing();

  /// Adds to the totals of the banners with these ids; nothing says who it was.
  Future<void> count({Set<String> shown = const {}, Set<String> tapped = const {}});
}
