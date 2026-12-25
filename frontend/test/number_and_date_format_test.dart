import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(initializeDateFormatting);

  test('amounts and counts follow the chosen language', () {
    expect(1234.5.asCurrency('en_US'), '฿1,234.50');
    expect(1200.asCompact('en_US'), '1.2K');
    expect(12.5.asDecimal('en_US'), '12.5');
    expect(0.125.asPercent('en_US'), '12.5%');
  });

  test('dates follow the chosen language and the time zone of the device', () {
    final moment = DateTime(2026, 12, 25, 14, 30);
    expect(moment.toUtc().shortDateTime24('en'), 'Dec 25 14:30');
    expect(moment.toUtc().mediumDateTime24('en'), 'Dec 25, 2026 14:30');
    expect(moment.shortDate('th'), contains('ธ.ค.'));
    expect(DateTime(2026, 12, 25).longDay('en'), 'December 25, 2026');
    expect(DateTime(2026, 1, 2).isoDay(), '2026-01-02');
  });
}
