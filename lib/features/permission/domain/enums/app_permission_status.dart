enum AppPermissionStatus {
  denied(3),

  granted(0),

  limited(2),

  provisional(1),

  restricted(4),

  permanentlyDenied(5);

  const AppPermissionStatus(this.restrictionRank);

  final int restrictionRank;

  bool get isGranted =>
      this == granted || this == limited || this == provisional;

  bool get requiresSettings => this == permanentlyDenied || this == restricted;
}
