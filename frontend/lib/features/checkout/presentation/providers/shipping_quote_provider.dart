import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/checkout/data/repositories/shipping_repository_impl.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/shipping_quote.dart';
import 'package:ecommerce_frontend/features/checkout/domain/repositories/shipping_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'shipping_quote_provider.g.dart';

@riverpod
ShippingRepository shippingRepository(Ref ref) => ShippingRepositoryImpl(ref.watch(dioProvider));

/// The delivery charges of the lines encoded in [linesKey] (see
/// [shippingQuoteKey]). An empty selection ships nothing.
@riverpod
Future<ShippingQuote> shippingQuote(Ref ref, String linesKey) async {
  ref.watch(sessionEpochProvider);
  final lines = shippingQuoteLines(linesKey);
  if (lines.isEmpty) return const ShippingQuote(sellers: [], shippingSatang: 0);
  return ref.watch(shippingRepositoryProvider).quote(lines);
}
