enum CrashVerdict {
  none,
  watching,
  crash,
  notRiding,
  keptMoving,
  inconclusive;

  bool get isFinal => this != none && this != watching;
}
