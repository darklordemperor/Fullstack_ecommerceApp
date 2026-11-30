import 'dart:convert';

/// Customer password rule, mirroring the backend's `usecase.ValidatePassword`
/// so the form rejects what the API would reject before a round trip.
///
/// At least [minLength] characters, at most [maxBytes] UTF-8 bytes (bcrypt's
/// input limit), and at least one letter and one digit. Upper case, symbols,
/// spaces and Thai letters are all allowed.
abstract final class PasswordPolicy {
  static const minLength = 8;
  static const maxBytes = 72;

  static final _letter = RegExp(r'\p{L}', unicode: true);
  static final _digit = RegExp(r'\p{Nd}', unicode: true);

  static bool isValid(String password) {
    if (utf8.encode(password).length > maxBytes) return false;
    return password.runes.length >= minLength &&
        _letter.hasMatch(password) &&
        _digit.hasMatch(password);
  }
}
