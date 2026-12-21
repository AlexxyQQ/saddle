abstract final class RejectMessage {
  static const String fallback = 'Riding now, will call you back.';
  static const int max = 160;

  static String text({required String custom}) {
    final trimmed = custom.trim();
    final value = trimmed.isEmpty ? fallback : trimmed;
    return value.length > max ? value.substring(0, max) : value;
  }
}
