import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/shipping_quote.dart';
import 'package:ecommerce_frontend/features/checkout/domain/repositories/shipping_repository.dart';

class ShippingRepositoryImpl implements ShippingRepository {
  ShippingRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<ShippingQuote> quote(List<ShippingQuoteLine> lines) async {
    final response = await _dio.post<Object?>(
      '/cart/shipping-quote',
      data: {
        'lines': [
          for (final line in lines)
            {
              'product_id': line.productId,
              if (line.variantId.isNotEmpty) 'variant_id': line.variantId,
              'quantity': line.quantity,
            },
        ],
      },
    );
    return ShippingQuote.fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
