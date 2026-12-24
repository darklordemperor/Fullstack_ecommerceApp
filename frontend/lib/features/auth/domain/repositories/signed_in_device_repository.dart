import 'package:ecommerce_frontend/features/auth/domain/entities/signed_in_device.dart';

/// Domain contract for the devices the account is signed in on.
abstract interface class SignedInDeviceRepository {
  /// This device first.
  Future<List<SignedInDevice>> devices();

  Future<void> signOut(String id);

  /// Signs out every device but this one.
  Future<void> signOutOthers();
}
