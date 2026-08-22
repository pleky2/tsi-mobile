/// Indonesian mobile number handling for the address form.
///
/// Accepts `08xxxxxxxxxx`, `+628xxxxxxxxx` or `628xxxxxxxxx` with optional
/// spaces, dashes or dots, and normalises to the local `08…` form couriers
/// dial. Indonesian mobile numbers are 10–13 digits in local form.
library;

final RegExp _separators = RegExp(r'[\s\-.()]');

/// Strips separators and rewrites a `+62`/`62` prefix to the local `0`.
/// Returns the cleaned digits even when they are not a valid number, so the
/// caller can validate with [isValidIndonesianMobile].
String normalizeIndonesianMobile(String raw) {
  var digits = raw.trim().replaceAll(_separators, '');
  if (digits.startsWith('+62')) {
    digits = '0${digits.substring(3)}';
  } else if (digits.startsWith('62') && digits.length > 10) {
    digits = '0${digits.substring(2)}';
  }
  return digits;
}

/// Whether [raw] is a dialable Indonesian mobile number after normalisation.
bool isValidIndonesianMobile(String raw) {
  final digits = normalizeIndonesianMobile(raw);
  return RegExp(r'^08\d{8,11}$').hasMatch(digits);
}
