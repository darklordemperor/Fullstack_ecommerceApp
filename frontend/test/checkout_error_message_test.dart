import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final language in ['en', 'th']) {
    test('stock rejection gives actionable localized copy in $language', () {
      final options = RequestOptions(path: '/cart/checkout');
      final error = DioException.badResponse(
        statusCode: 400,
        requestOptions: options,
        response: Response<Object?>(
          requestOptions: options,
          statusCode: 400,
          data: {'error': 'quantity is greater than available stock', 'trace_id': 'stock-request'},
        ),
      );
      expect(
        friendlyError(error, lookupAppLocalizations(Locale(language))),
        language == 'en'
            ? 'Not enough stock is available. Reduce the quantity and try again. Reference: stock-request'
            : 'สินค้าในสต็อกไม่เพียงพอ กรุณาลดจำนวนแล้วลองอีกครั้ง Reference: stock-request',
      );
    });
  }
}
