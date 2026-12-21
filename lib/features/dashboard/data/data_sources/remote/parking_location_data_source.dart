abstract interface class IParkingLocationDataSource {
  Future<({double latitude, double longitude})> currentPosition();
  Future<String?> place({required double latitude, required double longitude});
}
