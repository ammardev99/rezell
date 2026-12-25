// phone_normalizer.dart
//
// Canonical phone-number normalization.
// MVP assumption: Pakistan (+92). Change _countryCode to port to another market.
//
// Examples:
//   "0300-1234567"    -> "923001234567"
//   "+92 300 1234567" -> "923001234567"
//   "3001234567"      -> "923001234567"
//   "923001234567"    -> "923001234567"

class PhoneNormalizer {
  PhoneNormalizer._();

  static const String _countryCode = '92';
  static const int _nationalLength = 10; // e.g. 3001234567

  /// Normalize to digits-only, with country code.
  /// Returns "" if input has no digits.
  static String normalize(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';

    // 03001234567 -> 923001234567
    if (digits.length == 11 && digits.startsWith('0')) {
      return '$_countryCode${digits.substring(1)}';
    }

    // 3001234567 -> 923001234567
    if (digits.length == _nationalLength) {
      return '$_countryCode$digits';
    }

    // Already has country code or unusual length — return as-is.
    return digits;
  }

  /// Basic validity check for a Pakistani mobile number.
  /// Expects `92` + 10 digits, where the national part starts with `3`.
  static bool isValid(String raw) {
    final n = normalize(raw);
    if (n.length != _countryCode.length + _nationalLength) return false;
    if (!n.startsWith('${_countryCode}3')) return false;
    return true;
  }

  /// Pretty display: "0300 1234567".
  /// Falls back to [raw] if it can't be recognized.
  static String display(String raw) {
    final n = normalize(raw);
    if (n.length == 12 && n.startsWith(_countryCode)) {
      final national = '0${n.substring(2)}'; // 03001234567
      return '${national.substring(0, 4)} ${national.substring(4)}';
    }
    return raw;
  }
}