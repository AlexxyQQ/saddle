enum CrashMessageMode {
  silentSms,
  composeSms;

  bool get sendsByItself => this == silentSms;
}
