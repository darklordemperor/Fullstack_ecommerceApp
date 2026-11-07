import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'coupon_stack_provider.g.dart';

@riverpod
class CouponStack extends _$CouponStack {
  bool _disposed = false;

  @override
  AsyncValue<CouponStackQuoteModel?> build() {
    ref.onDispose(() => _disposed = true);
    return const AsyncData(null);
  }

  Future<void> apply(
    CouponSelectionModel selection,
    List<CouponQuoteLineModel> lines,
  ) async {
    if (!selection.hasCoupons || lines.isEmpty || state.isLoading) return;
    state = const AsyncLoading();
    final next = await AsyncValue.guard(
      () => ref.read(growthRepositoryProvider).quoteCouponStack(
            selection,
            lines,
          ),
    );
    if (_disposed) return;
    state = next;
  }

  void clear() {
    state = const AsyncData(null);
  }
}
