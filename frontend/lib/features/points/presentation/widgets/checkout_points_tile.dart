import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/points/presentation/providers/points_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Offers to pay a part of the checkout with points.
class CheckoutPointsTile extends ConsumerWidget {
  const CheckoutPointsTile({required this.usable, super.key});

  /// How many points this checkout takes.
  final int usable;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    child: SwitchListTile(
      key: AppWidgetKeys.checkoutPoints,
      secondary: const Icon(Icons.stars_rounded),
      title: Text(context.l10n.pointsUse(usable)),
      subtitle: Text(context.l10n.pointsUseHint),
      value: ref.watch(spendPointsProvider),
      onChanged: (spend) => ref.read(spendPointsProvider.notifier).choose(spend: spend),
    ),
  );
}
