enum CrashPhase {
  idle,
  counting,
  sending,
  finished;

  bool get isActive => this != idle;
}
