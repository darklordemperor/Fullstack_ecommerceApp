import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// How long the shop packs and its parcels travel. All empty shows customers
/// no dates.
class DeliveryTimesFields extends StatelessWidget {
  const DeliveryTimesFields({
    required this.packing,
    required this.shortest,
    required this.longest,
    super.key,
  });

  final TextEditingController packing;
  final TextEditingController shortest;
  final TextEditingController longest;

  /// The days as typed; only meaningful once the form is valid.
  static DeliveryTimesModel read(
    TextEditingController packing,
    TextEditingController shortest,
    TextEditingController longest,
  ) => .new(
    packingDays: _days(packing) ?? 0,
    minDays: _days(shortest) ?? 0,
    maxDays: _days(longest) ?? 0,
  );

  static int? _days(TextEditingController field) => .tryParse(field.text.trim());

  bool get _unused => [packing, shortest, longest].every((field) => field.text.trim().isEmpty);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const most = DeliveryTimesModel.maxDeliveryDays;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(l10n.deliveryTimesTitle, style: Theme.of(context).textTheme.titleMedium),
        AppSpace.gapXs,
        Text(l10n.deliveryTimesHelp),
        AppSpace.gapMd,
        DeliveryDaysField(
          key: AppWidgetKeys.sellerPackingDaysField,
          controller: packing,
          label: l10n.packingDaysField,
          validator: () {
            final days = packing.text.trim().isEmpty ? 0 : _days(packing);
            if (days != null && days <= DeliveryTimesModel.maxPackingDays) return null;
            return l10n.packingDaysInvalid(DeliveryTimesModel.maxPackingDays);
          },
        ),
        AppSpace.gapMd,
        DeliveryDaysField(
          key: AppWidgetKeys.sellerDeliveryMinField,
          controller: shortest,
          label: l10n.deliveryMinDaysField,
          validator: () {
            if (_unused) return null;
            final days = _days(shortest) ?? 0;
            return days >= 1 && days <= most ? null : l10n.deliveryDaysInvalid(most);
          },
        ),
        AppSpace.gapMd,
        DeliveryDaysField(
          key: AppWidgetKeys.sellerDeliveryMaxField,
          controller: longest,
          label: l10n.deliveryMaxDaysField,
          validator: () {
            if (_unused) return null;
            final days = _days(longest) ?? 0;
            if (days < 1 || days > most) return l10n.deliveryDaysInvalid(most);
            return days < (_days(shortest) ?? 0) ? l10n.deliveryMaxBelowMin : null;
          },
        ),
      ],
    );
  }
}

@visibleForTesting
class DeliveryDaysField extends StatelessWidget {
  const DeliveryDaysField({
    required this.controller,
    required this.label,
    required this.validator,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? Function() validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: .number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        errorMaxLines: 3,
        prefixIcon: const Icon(Icons.event_available_outlined),
      ),
      validator: (_) => validator(),
    );
  }
}
