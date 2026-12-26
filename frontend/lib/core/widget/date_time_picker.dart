import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a day within the next [days] and then a time; null when either
/// was closed. [name] identifies the dialogs' routes.
Future<DateTime?> pickDateAndTime(
  BuildContext context, {
  required String name,
  required int days,
  DateTime? initial,
}) async {
  final now = DateTimeX.nowLocal();
  final start = initial != null && initial.isAfter(now) ? initial : now;
  final day = await showDatePicker(
    context: context,
    routeSettings: RouteSettings(name: '$name-date'),
    firstDate: now,
    lastDate: now.add(Duration(days: days)),
    initialDate: start,
  );
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    routeSettings: RouteSettings(name: '$name-time'),
    initialTime: .fromDateTime(initial ?? now.add(const Duration(hours: 1))),
  );
  if (time == null) return null;
  return DateTime(day.year, day.month, day.day, time.hour, time.minute);
}
