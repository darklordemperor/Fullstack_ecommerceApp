import 'package:ecommerce_frontend/features/checkout/domain/entities/shipping_quote.dart';

abstract interface class ShippingRepository {
  /// What each shop charges to deliver these lines, as checkout would.
  Future<ShippingQuote> quote(List<ShippingQuoteLine> lines);
}
