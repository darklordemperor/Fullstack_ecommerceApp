/// Where a parcel is, for carriers that are followed automatically.
enum ParcelStatus { pickedUp, inTransit, outForDelivery }

/// One step of a parcel on its way.
class ParcelEvent {
  const ParcelEvent({required this.status, required this.at});

  final ParcelStatus status;
  final DateTime at;

  /// The steps this version knows; a newer server may report others.
  static List<ParcelEvent> listFrom(Object? json) => [
    for (final item in json is List ? json : const <Object?>[])
      if (item is Map)
        if ((_statusOf(item['status']), DateTime.tryParse('${item['at']}')) case (
          final status?,
          final at?,
        ))
          ParcelEvent(status: status, at: at),
  ];

  static ParcelStatus? _statusOf(Object? value) => switch (value) {
    'picked_up' => .pickedUp,
    'in_transit' => .inTransit,
    'out_for_delivery' => .outForDelivery,
    _ => null,
  };
}
