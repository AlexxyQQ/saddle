final class RideZone {
  const RideZone({required this.utc});

  static const RideZone local = RideZone(utc: false);
  static const RideZone universal = RideZone(utc: true);

  final bool utc;

  DateTime at({required int ms}) =>
      DateTime.fromMillisecondsSinceEpoch(ms, isUtc: utc);

  DateTime day({required int ms}) {
    final time = at(ms: ms);
    return DateTime.utc(time.year, time.month, time.day);
  }

  int startOfDay({required DateTime day}) =>
      (utc
              ? DateTime.utc(day.year, day.month, day.day)
              : DateTime(day.year, day.month, day.day))
          .millisecondsSinceEpoch;

  DateTime today({required DateTime now}) =>
      day(ms: now.millisecondsSinceEpoch);

  static DateTime addDays({required DateTime day, required int days}) =>
      DateTime.utc(day.year, day.month, day.day + days);

  static DateTime month({required DateTime day}) =>
      DateTime.utc(day.year, day.month);

  static DateTime addMonths({required DateTime month, required int months}) =>
      DateTime.utc(month.year, month.month + months);
}
