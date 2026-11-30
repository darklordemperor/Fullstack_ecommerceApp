import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';

/// The signed-in user's privacy controls.
abstract interface class PrivacyRepository {
  Future<ConsentState> consents();

  /// Accepts [acceptPolicyVersion] and/or sets marketing consent; at least
  /// one must be given. Returns the stored state.
  Future<ConsentState> updateConsents({String? acceptPolicyVersion, bool? marketing});

  /// Everything stored about the user, as indented JSON text.
  Future<String> exportData();
}
