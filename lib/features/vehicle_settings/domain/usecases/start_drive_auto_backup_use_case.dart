import 'package:injectable/injectable.dart';

import '../services/drive_auto_backup.dart';

@lazySingleton
class StartDriveAutoBackupUseCase {
  const StartDriveAutoBackupUseCase({required IDriveAutoBackup autoBackup})
    : _autoBackup = autoBackup;

  final IDriveAutoBackup _autoBackup;

  void call() => _autoBackup.start();
}
