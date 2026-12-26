import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';

/// Domain contract for authentication data access.
///
/// The presentation layer depends on this abstraction (through use cases),
/// never on the Dio-backed implementation — so the data source can be swapped
/// or faked in tests without touching the auth flow. Kept as pure Dart: no
/// Flutter, Dio, or storage imports leak in here.
abstract interface class AuthRepository {
  Future<UserModel> register(Map<String, dynamic> body);
  Future<({String token, String refreshToken, UserModel user})> login(
    String email,
    String password, {
    String? twoFactorCode,
  });
  Future<UserModel> me();
  Future<UserModel> updateProfile(Map<String, dynamic> body);
  Future<void> applySeller(String shopName, String shopLocation, String taxPayerNumber);

  /// Changes the signed-in user's password. The server ends every other
  /// session and returns a fresh token pair for this device.
  Future<({String token, String refreshToken, UserModel user})> changePassword(
    String currentPassword,
    String newPassword,
  );

  /// Asks for a reset code by email. The API answers the same way whether or
  /// not the email has an account.
  Future<void> requestPasswordReset(String email);

  /// Sets a new password with the emailed code; the user then signs in.
  Future<void> resetPassword(String email, String code, String newPassword);

  /// Emails a verification code to the signed-in user.
  Future<void> requestEmailVerification();

  /// Confirms the signed-in user's email and returns the updated user.
  Future<UserModel> verifyEmail(String code);

  /// Emails a code to [newEmail] after checking the password; the account
  /// keeps its address until the code comes back.
  Future<void> requestEmailChange(String newEmail, String password);

  /// Moves the account to the address the code was sent to.
  Future<UserModel> confirmEmailChange(String code);

  /// Deletes the signed-in customer's account after re-checking the password.
  /// The server erases personal data and ends every session.
  Future<void> deleteAccount(String password);

  /// Revokes the refresh token server-side (best-effort on logout).
  Future<void> logout(String refreshToken);
}
