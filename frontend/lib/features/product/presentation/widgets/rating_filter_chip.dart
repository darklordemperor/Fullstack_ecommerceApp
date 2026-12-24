import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:material_ui/material_ui.dart';

/// "4 stars and up", beside the other filters of a product list.
class RatingFilterChip extends StatelessWidget {
  const RatingFilterChip({required this.minRating, required this.onChanged, super.key});

  static const fourStars = 4;

  /// The rating chosen now; null for every product.
  final int? minRating;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => FilterChip(
    key: AppWidgetKeys.ratingFilter,
    avatar: const Icon(Icons.star_rounded),
    label: Text(context.l10n.ratingFourUp),
    selected: minRating != null,
    showCheckmark: false,
    onSelected: (selected) => onChanged(selected ? fourStars : null),
  );
}
