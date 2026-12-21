enum CareUrgency {
  ok,
  soon,
  overdue,
  unknown;

  bool get isDue => this == CareUrgency.soon || this == CareUrgency.overdue;

  int get rank => switch (this) {
    CareUrgency.overdue => 0,
    CareUrgency.soon => 1,
    CareUrgency.ok => 2,
    CareUrgency.unknown => 3,
  };
}
