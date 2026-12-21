import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart'
    show GoogleSignInPlatform;
import 'package:injectable/injectable.dart';

import '../data_sources/remote/drive_client_config.dart';
import '../data_sources/remote/drive_files_data_source.dart';

@module
abstract class DriveBackupModule {
  @lazySingleton
  GoogleSignIn get googleSignIn => GoogleSignIn.instance;

  @lazySingleton
  GoogleSignInPlatform get googleSignInPlatform =>
      GoogleSignInPlatform.instance;

  @lazySingleton
  DriveClientConfig get driveClientConfig => DriveClientConfig.platform();

  @Named('driveBackupDio')
  @lazySingleton
  Dio get driveDio => Dio(
    BaseOptions(
      baseUrl: 'https://${DriveFilesDataSource.host}',
      connectTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(minutes: 2),
      receiveTimeout: const Duration(minutes: 2),
      followRedirects: false,
    ),
  );
}
