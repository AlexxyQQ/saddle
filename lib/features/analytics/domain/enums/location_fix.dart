enum LocationFix {
  off,
  unavailable,
  searching,
  weak,
  good;

  bool get isActive => this != off && this != unavailable;

  bool get hasFix => this == good;
}
