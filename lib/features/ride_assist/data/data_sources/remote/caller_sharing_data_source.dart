abstract interface class ICallerSharingDataSource {
  bool get supported;

  Stream<bool> authorized();

  Future<void> share({required String? address});

  Future<void> dispose();
}
