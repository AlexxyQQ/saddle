class RequestPacer {
  RequestPacer({
    required Duration gap,
    DateTime Function() clock = DateTime.now,
  }) : _gap = gap,
       _clock = clock;

  final Duration _gap;
  final DateTime Function() _clock;
  DateTime? _next;

  Future<void> pace() async {
    final now = _clock();
    final next = _next;
    final slot = next != null && next.isAfter(now) ? next : now;
    _next = slot.add(_gap);
    final wait = slot.difference(now);
    if (wait > Duration.zero) {
      await Future<void>.delayed(wait);
    }
  }
}
