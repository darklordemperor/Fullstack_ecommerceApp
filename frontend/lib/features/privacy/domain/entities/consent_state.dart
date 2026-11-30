/// Version of the privacy policy text this app shows. Registration and
/// acceptance send it, and the API accepts only its current version, so bump
/// it together with the backend's `model.PrivacyPolicyVersion` and the text.
const privacyPolicyVersion = '2026-11-30';

/// The signed-in user's consents (GET/PUT /users/me/consents).
class ConsentState {
  const ConsentState({
    required this.policyVersion,
    required this.policyAccepted,
    required this.marketing,
  });

  /// The policy version the API currently requires.
  final String policyVersion;

  /// Whether the user accepted [policyVersion]. Accounts created before
  /// consents were recorded start without it.
  final bool policyAccepted;

  /// Optional consent to promotions; off unless the user opted in.
  final bool marketing;

  factory ConsentState.fromJson(Map<String, dynamic> json) => ConsentState(
        policyVersion: json['privacy_policy_version'] as String? ?? '',
        policyAccepted: json['privacy_policy_accepted'] as bool? ?? false,
        marketing: json['marketing'] as bool? ?? false,
      );
}
