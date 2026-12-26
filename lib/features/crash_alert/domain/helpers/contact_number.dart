abstract final class ContactNumber {
  static const int minDigits = 7;
  static const int maxDigits = 15;

  static String? normalise({required String raw}) {
    final trimmed = raw.trim();
    final plus = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < minDigits || digits.length > maxDigits) {
      return null;
    }
    if (RegExp(r'[^0-9+\s\-().]').hasMatch(trimmed)) {
      return null;
    }
    return plus ? '+$digits' : digits;
  }
}
