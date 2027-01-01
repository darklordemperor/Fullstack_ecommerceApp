import 'package:intl/intl.dart';

abstract final class DateTimeX {
  static DateTime nowLocal() => .timestamp().toLocal();

  static DateTime nowUtc() => .timestamp();

  /// Microseconds since 1970, to tell two moments or two keys apart.
  static int nowMicros() => nowUtc().microsecondsSinceEpoch;
}

/// Dates and times as people read them. A `locale` is the app's language, as
/// in `Localizations.localeOf(context).toLanguageTag()`. All but the last two
/// turn a moment into the device's time first.
extension DateTimeFormatting on DateTime {
  String reservationExpiry(String locale) => mediumDateTime(locale);

  /// Dec 25, 2026
  String mediumDate(String locale) => DateFormat.yMMMd(locale).format(toLocal());

  /// Dec 25, 2026 2:30 PM
  String mediumDateTime(String locale) => DateFormat.yMMMd(locale).add_jm().format(toLocal());

  /// Dec 25, 2026 14:30
  String mediumDateTime24(String locale) => DateFormat.yMMMd(locale).add_Hm().format(toLocal());

  /// Dec 25
  String shortDate(String locale) => DateFormat.MMMd(locale).format(toLocal());

  /// Dec 25 14:30
  String shortDateTime24(String locale) => DateFormat.MMMd(locale).add_Hm().format(toLocal());

  /// December 25, 2026, for a calendar day without a time.
  String longDay(String locale) => DateFormat.yMMMMd(locale).format(this);

  /// Saturday
  String weekdayName(String locale) => DateFormat.EEEE(locale).format(this);

  /// 2026-12-25, the API's calendar day.
  String isoDay() => DateFormat('yyyy-MM-dd', 'en').format(this);
}
