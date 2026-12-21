import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/error/failure.dart';

abstract final class DriveFailureMapper {
  static const int incompatible = 409;
  static const int tooLarge = 413;
  static const int recording = 423;
  static const int misconfigured = 412;
  static const int storageFull = 507;
  static const int rateLimited = 429;

  static Failure map({required Failure failure}) => Failure(
    messageKey: messageKey(failure: failure),
    type: failure.type,
    statusCode: failure.statusCode,
  );

  static String messageKey({required Failure failure}) =>
      switch (failure.type) {
        FailureType.cancelled =>
          LocaleKeys.features_driveBackup_errors_cancelled,
        FailureType.unauthorized =>
          LocaleKeys.features_driveBackup_errors_reconnect,
        FailureType.forbidden => LocaleKeys.features_driveBackup_errors_denied,
        FailureType.network || FailureType.timeout || FailureType.certificate =>
          LocaleKeys.features_driveBackup_errors_offline,
        FailureType.server => switch (failure.statusCode) {
          storageFull => LocaleKeys.features_driveBackup_errors_storageFull,
          _ => LocaleKeys.features_driveBackup_errors_unavailable,
        },
        FailureType.cache => LocaleKeys.features_driveBackup_errors_empty,
        FailureType.notFound => LocaleKeys.features_driveBackup_errors_noBackup,
        FailureType.validation => switch (failure.statusCode) {
          tooLarge => LocaleKeys.features_driveBackup_errors_tooLarge,
          recording => LocaleKeys.features_driveBackup_errors_recording,
          incompatible => LocaleKeys.features_driveBackup_errors_incompatible,
          misconfigured => LocaleKeys.features_driveBackup_errors_setup,
          _ => LocaleKeys.features_driveBackup_errors_failed,
        },
        FailureType.parse => LocaleKeys.features_driveBackup_errors_corrupt,
        FailureType.permission =>
          LocaleKeys.features_driveBackup_errors_signInFailed,
        FailureType.storage ||
        FailureType.bluetooth ||
        FailureType.unknown => LocaleKeys.features_driveBackup_errors_failed,
      };
}
