enum LocalBackupTrigger {
  manual,
  automatic,
  export;

  bool get interactive => this != LocalBackupTrigger.automatic;
}
