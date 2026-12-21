enum CallerSharingStatus {
  off,
  waiting,
  needsAccess,
  active;

  bool get enabled => this != off;

  bool get isActive => this == active;
}
