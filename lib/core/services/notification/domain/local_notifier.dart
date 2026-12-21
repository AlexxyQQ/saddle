abstract interface class ILocalNotifier {
  Future<void> show({
    required int id,
    required String title,
    required String body,
  });
}
