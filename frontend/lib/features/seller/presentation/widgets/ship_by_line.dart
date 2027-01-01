import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:material_ui/material_ui.dart';

/// The day an order should be handed over, standing out once it is over.
class ShipByLine extends StatelessWidget {
  const ShipByLine({required this.day, super.key});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final now = DateTimeX.nowLocal();
    final late = day.isBefore(DateTime(now.year, now.month, now.day));
    final date = day.shortDate(Localizations.localeOf(context).toLanguageTag());
    return Text(
      late ? context.l10n.shipByLate(date) : context.l10n.shipBy(date),
      style: TextStyle(fontWeight: .w700, color: late ? Theme.of(context).colorScheme.error : null),
    );
  }
}
