// phone_normalizer.dart
//
// Global phone-number normalization & lenient validation.
// Supports an optional default country calling code (e.g. from company setup)
// while allowing free-hand international entry and legacy local numbers.

class PhoneNormalizer {
  PhoneNormalizer._();

  static final RegExp _nonDigits = RegExp(r'[^0-9]');
  static final RegExp _digitsOnly = RegExp(r'^[0-9]{6,15}$');

  /// Normalize to digits-only.
  /// - Strips formatting, leading '+', and international '00' exit prefix.
  /// - If [defaultCountryCode] is provided (e.g. '92', '1', '44'), converts
  ///   local trunk numbers (e.g. '03327799494' -> '923327799494').
  static String normalize(String raw, {String? defaultCountryCode}) {
    var digits = raw.trim().replaceAll(_nonDigits, '');
    if (digits.isEmpty) return '';

    if (digits.startsWith('00') && digits.length > 4) {
      digits = digits.replaceFirst(RegExp(r'^00+'), '');
    }

    final cc = defaultCountryCode?.replaceAll(_nonDigits, '') ?? '';
    if (cc.isNotEmpty && !digits.startsWith(cc)) {
      // Local trunk format like 03327799494 -> <cc>3327799494
      if (digits.startsWith('0') && digits.length >= 8 && digits.length <= 12) {
        final withoutZero = digits.replaceFirst(RegExp(r'^0+'), '');
        if (withoutZero.isNotEmpty) {
          return '$cc$withoutZero';
        }
      }
    }

    return digits;
  }

  /// Lenient check for global/free-hand entry.
  /// Empty is allowed when [allowEmpty] is true.
  static bool isValid(
    String raw, {
    String? defaultCountryCode,
    bool allowEmpty = false,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return allowEmpty;

    final normalized = normalize(
      trimmed,
      defaultCountryCode: defaultCountryCode,
    );
    return _digitsOnly.hasMatch(normalized);
  }

  /// Human-readable display; falls back to trimmed [raw] if non-standard.
  static String display(String raw, {String? defaultCountryCode}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    final n = normalize(trimmed, defaultCountryCode: defaultCountryCode);
    if (!_digitsOnly.hasMatch(n)) return trimmed;

    if (n.length == 12) {
      return '+${n.substring(0, 2)} ${n.substring(2, 5)} ${n.substring(5)}';
    }
    if (n.length == 11 && n.startsWith('1')) {
      return '+1 ${n.substring(1, 4)} ${n.substring(4, 7)} ${n.substring(7)}';
    }
    return '+$n';
  }

  /// Digits for `tel:` / `https://wa.me/<digits>`.
  static String digitsForLaunch(String raw, {String? defaultCountryCode}) {
    final n = normalize(raw, defaultCountryCode: defaultCountryCode);
    return _digitsOnly.hasMatch(n) ? n : '';
  }
}
