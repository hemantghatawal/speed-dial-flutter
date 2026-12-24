/// Lightweight phone-number normalization.
///
/// Not a full libphonenumber implementation: it produces a stable canonical
/// form good enough for equality and search, and preserves any
/// explicit country code.
class PhoneNumberService {
  const PhoneNumberService();
  static final _nonDigit = RegExp(r'[^0-9]');

  /// Canonical form: leading `+` (if present in input) followed by digits only.
  /// `"098-765 43210"` → `"09876543210"`, `"+91 98765-43210"` → `"+919876543210"`.
  String normalize(String raw) {
    final trimmed = raw.trim();
    final digits = trimmed.replaceAll(_nonDigit, '');
    if (digits.isEmpty) return '';
    return trimmed.startsWith('+') ? '+$digits' : digits;
  }

  /// Digits only, for search.
  String digitsOnly(String raw) => raw.replaceAll(_nonDigit, '');

  /// A number is plausibly dialable if it has at least 3 digits.
  bool isValid(String raw) => digitsOnly(raw).length >= 3;

  /// Loose match for search: true if [query]'s digits occur in [number]'s.
  bool matches(String number, String query) {
    final q = digitsOnly(query);
    if (q.isEmpty) return false;
    return digitsOnly(number).contains(q);
  }
}
