import 'package:ecommerce_frontend/features/home/domain/entities/tab_badge_counts.dart';

abstract interface class TabBadgeRepository {
  Future<TabBadgeCounts> counts();
}
