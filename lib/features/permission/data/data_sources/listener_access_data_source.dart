abstract interface class IListenerAccessDataSource {
  bool get isSupported;

  Future<bool> isEnabled();

  Future<void> openSettings();
}
