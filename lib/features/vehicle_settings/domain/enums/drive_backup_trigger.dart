enum DriveBackupTrigger {
  manual,
  automatic;

  bool get interactive => this == DriveBackupTrigger.manual;
}
