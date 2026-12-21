abstract interface class INavigationActivity {
  bool get active;

  Stream<bool> get changes;

  void update({required bool active});
}
