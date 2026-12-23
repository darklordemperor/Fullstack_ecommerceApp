import 'package:intl/intl.dart';

/// Baht amounts shown to people. [locale] is the app's money locale
/// (`ref.watch(moneyLocaleProvider)`), so digits and grouping follow the chosen language.
extension BahtFormatting on num {
  String asCurrency(String locale) =>
      NumberFormat.currency(locale: locale, symbol: '\u0E3F').format(this);
}
