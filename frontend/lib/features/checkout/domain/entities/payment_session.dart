class PaymentSession {
  const PaymentSession({
    required this.provider,
    required this.clientSecret,
    required this.reference,
    required this.status,
    required this.isMock,
    this.publishableKey,
  });

  final String provider;
  final String? publishableKey;
  final String clientSecret;
  final String reference;
  final String status;
  final bool isMock;

  factory PaymentSession.fromJson(Map<String, dynamic> json) {
    return PaymentSession(
      provider: json['provider'] as String,
      publishableKey: json['publishable_key'] as String?,
      clientSecret: json['client_secret'] as String,
      reference: json['reference'] as String,
      status: json['status'] as String,
      isMock: json['is_mock'] as bool? ?? false,
    );
  }
}
