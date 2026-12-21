import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/error/failure.dart';
import 'drive_failure_mapper.dart';

abstract final class LocalBackupFailureMapper {
  static Failure map({required Failure failure}) => Failure(
    messageKey: messageKey(failure: failure),
    type: failure.type,
    statusCode: failure.statusCode,
  );

  static String messageKey({required Failure failure}) =>
      switch (failure.type) {
        FailureType.cache => LocaleKeys.features_localBackup_errors_empty,
        FailureType.notFound => LocaleKeys.features_localBackup_errors_noBackup,
        FailureType.validation => switch (failure.statusCode) {
          DriveFailureMapper.tooLarge =>
            LocaleKeys.features_localBackup_errors_tooLarge,
          DriveFailureMapper.recording =>
            LocaleKeys.features_localBackup_errors_recording,
          DriveFailureMapper.incompatible =>
            LocaleKeys.features_localBackup_errors_incompatible,
          _ => LocaleKeys.features_localBackup_errors_failed,
        },
        FailureType.parse => LocaleKeys.features_localBackup_errors_corrupt,
        FailureType.cancelled ||
        FailureType.unauthorized ||
        FailureType.forbidden ||
        FailureType.network ||
        FailureType.timeout ||
        FailureType.certificate ||
        FailureType.server ||
        FailureType.permission ||
        FailureType.storage ||
        FailureType.bluetooth ||
        FailureType.unknown => LocaleKeys.features_localBackup_errors_failed,
      };
}
