import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'product_comparison_provider.g.dart';

/// More would not fit beside each other on a phone.
const maxComparedProducts = 4;

/// The products chosen for comparing, by id, oldest first. They stay on the
/// device, only while the app runs, and are forgotten at sign-out.
@Riverpod(keepAlive: true)
class ProductComparison extends _$ProductComparison {
  @override
  List<String> build() {
    ref.watch(sessionEpochProvider);
    return const [];
  }

  /// Adds or removes a product; false when four are chosen already.
  bool toggle(String productId) {
    if (state.contains(productId)) {
      state = [
        for (final id in state)
          if (id != productId) id,
      ];
      return true;
    }
    if (state.length >= maxComparedProducts) return false;
    state = [...state, productId];
    return true;
  }

  void clear() => state = const [];
}
