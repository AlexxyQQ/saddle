enum FixVerdict {
  accepted,
  held,
  inaccurate,
  jump,
  stale;

  bool get isUsable => this == accepted || this == held;
}
