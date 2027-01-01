import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The carrier of a parcel. Carriers whose parcels are followed automatically
/// are offered below it; any other name can be typed.
class ParcelCarrierField extends ConsumerWidget {
  const ParcelCarrierField({required this.controller, super.key});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followed = ref.watch(parcelCarriersProvider.select((state) => state.value)) ?? const [];
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        TextField(
          controller: controller,
          decoration: InputDecoration(labelText: context.l10n.carrier),
        ),
        if (followed.isNotEmpty) ...[
          AppSpace.gapSm,
          Text(
            context.l10n.parcelFollowedAutomatically,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Wrap(
            spacing: AppSpace.sm,
            children: [
              for (final carrier in followed)
                ActionChip(label: Text(carrier), onPressed: () => controller.text = carrier),
            ],
          ),
        ],
      ],
    );
  }
}
