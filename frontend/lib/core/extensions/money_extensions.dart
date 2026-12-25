import 'package:intl/intl.dart';

/// Numbers as people read them. `locale` is the app's money locale
/// (`ref.watch(moneyLocaleProvider)`), so digits and grouping follow the chosen language.
extension BahtFormatting on num {
  String asCurrency(String locale) =>
      NumberFormat.currency(locale: locale, symbol: '\u0E3F').format(this);

  /// 1.2K, for counts where the exact number does not matter.
  String asCompact(String locale) => NumberFormat.compact(locale: locale).format(this);

  /// 12.5, with as few decimals as it needs.
  String asDecimal(String locale) => NumberFormat.decimalPattern(locale).format(this);

  /// 0.125 as 12.5%.
  String asPercent(String locale) =>
      NumberFormat.decimalPercentPattern(locale: locale, decimalDigits: 1).format(this);
}
