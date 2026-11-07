import 'package:intl/intl.dart';

abstract final class DateTimeX {
  static DateTime nowLocal() => DateTime.timestamp().toLocal();
}

extension DateTimeFormatting on DateTime {
  String reservationExpiry(String locale) {
    return DateFormat.yMMMd(locale).add_jm().format(toLocal());
  }
}
