import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/domain/repositories/auth_repository.dart';

/// Use cases express one user intent each as a callable object. They keep the
/// view model (AuthNotifier) thin and make each action independently testable
/// and reusable. They contain no Flutter or transport code — only the flow.

/// Signs a user in and returns the token pair + user record.
class LoginUseCase {
  const LoginUseCase(this._repository);
  final AuthRepository _repository;

  Future<({String token, String refreshToken, UserModel user})> call(
    String email,
    String password, {
    String? twoFactorCode,
  }) => _repository.login(email, password, twoFactorCode: twoFactorCode);
}

/// Creates a new customer account.
class RegisterUseCase {
  const RegisterUseCase(this._repository);
  final AuthRepository _repository;

  Future<UserModel> call(Map<String, dynamic> body) => _repository.register(body);
}

/// Loads the currently authenticated user (used to restore a session).
class GetCurrentUserUseCase {
  const GetCurrentUserUseCase(this._repository);
  final AuthRepository _repository;

  Future<UserModel> call() => _repository.me();
}

/// Changes the password; returns the new token pair for this device.
class ChangePasswordUseCase {
  const ChangePasswordUseCase(this._repository);
  final AuthRepository _repository;

  Future<({String token, String refreshToken, UserModel user})> call(
    String currentPassword,
    String newPassword,
  ) => _repository.changePassword(currentPassword, newPassword);
}

/// Signed-out password recovery with an emailed code.
class ResetPasswordUseCase {
  const ResetPasswordUseCase(this._repository);
  final AuthRepository _repository;

  Future<void> requestCode(String email) => _repository.requestPasswordReset(email);

  Future<void> call(String email, String code, String newPassword) =>
      _repository.resetPassword(email, code, newPassword);
}

/// Email verification for the signed-in user.
class VerifyEmailUseCase {
  const VerifyEmailUseCase(this._repository);
  final AuthRepository _repository;

  Future<void> requestCode() => _repository.requestEmailVerification();

  Future<UserModel> call(String code) => _repository.verifyEmail(code);
}

/// Moves the account to another email address with a code sent there.
class ChangeEmailUseCase {
  const ChangeEmailUseCase(this._repository);
  final AuthRepository _repository;

  Future<void> requestCode(String newEmail, String password) =>
      _repository.requestEmailChange(newEmail, password);

  Future<UserModel> call(String code) => _repository.confirmEmailChange(code);
}

/// Permanently deletes the signed-in customer's account.
class DeleteAccountUseCase {
  const DeleteAccountUseCase(this._repository);
  final AuthRepository _repository;

  Future<void> call(String password) => _repository.deleteAccount(password);
}

/// Persists profile edits and returns the updated user.
class UpdateProfileUseCase {
  const UpdateProfileUseCase(this._repository);
  final AuthRepository _repository;

  Future<UserModel> call(Map<String, dynamic> body) => _repository.updateProfile(body);
}
