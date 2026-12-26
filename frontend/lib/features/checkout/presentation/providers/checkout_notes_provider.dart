import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'checkout_notes_provider.g.dart';

/// The notes typed on the checkout screen, by seller id. The screen keeps
/// them: the list unbuilds a field that scrolls away.
@riverpod
class CheckoutNotes extends _$CheckoutNotes {
  @override
  Map<String, String> build() => const {};

  void write(String sellerId, String note) => state = {...state, sellerId: note};
}
