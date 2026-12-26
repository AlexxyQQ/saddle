enum LapTrigger {
  start(1),
  stop(2);

  const LapTrigger(this.code);

  final int code;

  static LapTrigger? fromCode({required int? code}) {
    for (final trigger in values) {
      if (trigger.code == code) {
        return trigger;
      }
    }
    return null;
  }
}
