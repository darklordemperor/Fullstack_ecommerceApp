import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/date_time_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// How far ahead a product can be planned; the API allows ninety days.
const _planDays = 89;

/// Asks when a product goes on sale. A time that has passed is refused with a
/// message; the result is null then, as when the dialogs were closed.
Future<DateTime?> pickProductStart(BuildContext context, WidgetRef ref, {DateTime? initial}) async {
  final messenger = ref.read(appMessengerProvider);
  final picked = await pickDateAndTime(
    context,
    name: 'product-start',
    days: _planDays,
    initial: initial,
  );
  if (picked == null || picked.isAfter(DateTimeX.nowLocal())) return picked;
  if (context.mounted) messenger.show(context, context.l10n.productStartPassed);
  return null;
}

/// "Goes on sale": right away, or at a chosen time, for a new product.
class ProductStartField extends ConsumerWidget {
  const ProductStartField({super.key, required this.startsAt, required this.onChanged});

  final DateTime? startsAt;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final start = startsAt;
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          l10n.productStartTitle,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w700),
        ),
        AppSpace.gapSm,
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            ChoiceChip(
              label: Text(l10n.productStartNow),
              selected: start == null,
              onSelected: (_) => onChanged(null),
            ),
            ChoiceChip(
              key: AppWidgetKeys.productStartLater,
              label: Text(
                start == null
                    ? l10n.productStartLater
                    : start.shortDateTime24(Localizations.localeOf(context).toLanguageTag()),
              ),
              selected: start != null,
              onSelected: (_) async {
                final picked = await pickProductStart(context, ref, initial: start);
                if (picked != null) onChanged(picked);
              },
            ),
          ],
        ),
        if (start != null) ...[AppSpace.gapXs, Text(l10n.productStartHelp)],
      ],
    );
  }
}
