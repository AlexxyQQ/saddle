abstract interface class IRideExportDataSource {
  Future<void> share({required String csv, required String fileName});
}
