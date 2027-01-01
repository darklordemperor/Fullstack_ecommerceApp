import 'package:ecommerce_frontend/features/home/domain/entities/home_banner.dart';

/// The banners that run now.
// One operation is the whole contract.
// ignore: one_member_abstracts
abstract interface class HomeBannerRepository {
  Future<List<HomeBanner>> showing();
}
