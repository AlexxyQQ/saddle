import '../../../domain/entities/care_settings.dart';

abstract interface class ICareSettingsDataSource {
  CareSettings read();

  Future<void> save({required CareSettings settings});

  String? notifiedOn();

  Future<void> setNotifiedOn({required String day});
}
