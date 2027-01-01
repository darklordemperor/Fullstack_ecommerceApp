import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_holiday_banner.dart';
import 'package:material_ui/material_ui.dart';

/// [weekday] as in [DateTime.weekday]; the first of January 2024 was a Monday.
String _weekdayName(int weekday, String language) =>
    DateTime(2024, 1, weekday).weekdayName(language);

/// Where a shop chooses the days it packs nothing.
class ShopDaysOffFields extends StatelessWidget {
  const ShopDaysOffFields({required this.daysOff, required this.onChanged, super.key});

  final ShopDaysOffModel daysOff;
  final ValueChanged<ShopDaysOffModel> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(l10n.daysOffTitle, style: Theme.of(context).textTheme.titleMedium),
        AppSpace.gapXs,
        Text(l10n.daysOffHelp),
        AppSpace.gapSm,
        Wrap(
          spacing: AppSpace.sm,
          children: [
            for (int day = DateTime.monday; day <= DateTime.sunday; day++)
              FilterChip(
                key: AppWidgetKeys.shopDayOff(day),
                label: Text(_weekdayName(day, language)),
                selected: daysOff.weekdays.contains(day),
                onSelected: (_) => onChanged(daysOff.toggled(day)),
              ),
          ],
        ),
        AppSpace.gapSm,
        Wrap(
          spacing: AppSpace.sm,
          children: [
            for (final date in daysOff.dates)
              InputChip(
                label: Text(shopReturnDate(context, date)),
                deleteButtonTooltipMessage: l10n.daysOffRemoveDate,
                onDeleted: () => onChanged(daysOff.withoutDate(date)),
              ),
          ],
        ),
        OutlinedButton.icon(
          key: AppWidgetKeys.shopDayOffAdd,
          onPressed: daysOff.dates.length < ShopDaysOffModel.maxDates ? () => _add(context) : null,
          icon: const Icon(Icons.event_busy_outlined),
          label: Text(l10n.daysOffAddDate),
        ),
      ],
    );
  }

  Future<void> _add(BuildContext context) async {
    final today = DateUtils.dateOnly(.now());
    final day = await showDatePicker(
      context: context,
      routeSettings: const RouteSettings(name: 'shop-day-off'),
      helpText: context.l10n.daysOffAddDate,
      firstDate: today,
      lastDate: DateUtils.addDaysToDate(today, 365),
    );
    if (day != null && context.mounted) onChanged(daysOff.withDate(day.isoDay()));
  }
}

/// Tells customers on which days a shop packs nothing.
class ShopDaysOffLine extends StatelessWidget {
  const ShopDaysOffLine({required this.daysOff, super.key});

  final ShopDaysOffModel daysOff;

  /// Dates far ahead say little; the next few do.
  static const _datesShown = 3;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).toLanguageTag();
    final days = [
      for (final day in daysOff.weekdays) _weekdayName(day, language),
      for (final date in daysOff.dates.take(_datesShown)) shopReturnDate(context, date),
    ];
    return Row(
      crossAxisAlignment: .start,
      children: [
        const Icon(Icons.event_busy_outlined, size: AppIconSize.sm),
        AppSpace.gapSm,
        Expanded(child: Text(context.l10n.daysOffShown(days.join(', ')))),
      ],
    );
  }
}
