import 'package:injectable/injectable.dart';

import '../services/local_auto_backup.dart';

@lazySingleton
class StartLocalAutoBackupUseCase {
  const StartLocalAutoBackupUseCase({required ILocalAutoBackup autoBackup})
    : _autoBackup = autoBackup;

  final ILocalAutoBackup _autoBackup;

  void call() => _autoBackup.start();
}
