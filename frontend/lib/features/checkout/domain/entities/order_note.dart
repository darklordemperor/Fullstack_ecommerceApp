/// What the customer writes to one shop of a checkout.
abstract final class OrderNote {
  static const maxLength = 300;

  /// The notes of [sellerIds] as the API takes them, empty ones left out and
  /// in a fixed order, so that a repeated request is the same request.
  static Map<String, String> forSellers(Map<String, String> notes, Iterable<String> sellerIds) => {
    for (final sellerId in {...sellerIds}.toList()..sort())
      if (notes[sellerId]?.trim() case final note? when note.isNotEmpty) sellerId: note,
  };
}
