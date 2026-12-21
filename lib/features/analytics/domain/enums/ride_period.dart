enum RidePeriod {
  today(days: 1),
  week(days: 7),
  month(days: 30),
  year(days: 365),
  all();

  const RidePeriod({this.days});

  final int? days;

  bool get monthly => this == RidePeriod.year || this == RidePeriod.all;
}
