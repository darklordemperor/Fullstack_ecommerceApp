/// Why a user was signed out, for the login screen to explain in their
/// language. A plain sign-out has none.
enum SignOutReason {
  /// The session ended and could not be renewed.
  sessionExpired,

  /// A stored session could not be restored at start (network or server).
  sessionNotRestored,

  /// The user deleted their account.
  accountDeleted,
}
