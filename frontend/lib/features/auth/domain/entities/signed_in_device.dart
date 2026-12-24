/// One device or browser the account is signed in on.
class SignedInDevice {
  const SignedInDevice({
    required this.id,
    required this.name,
    required this.signedInAt,
    required this.lastUsedAt,
    required this.current,
  });

  factory SignedInDevice.fromJson(Map<String, dynamic> json) => SignedInDevice(
    id: json['id'] as String,
    name: json['device'] as String? ?? '',
    signedInAt: .parse(json['signed_in_at'] as String),
    lastUsedAt: .parse(json['last_used_at'] as String),
    current: json['current'] as bool? ?? false,
  );

  final String id;

  /// The model or browser; empty when unknown.
  final String name;
  final DateTime signedInAt;
  final DateTime lastUsedAt;

  /// The device this app runs on.
  final bool current;
}
