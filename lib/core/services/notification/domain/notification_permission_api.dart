abstract interface class INotificationPermissionApi {
  Future<bool> isPermissionGranted();

  Future<bool> requestPermission();
}
