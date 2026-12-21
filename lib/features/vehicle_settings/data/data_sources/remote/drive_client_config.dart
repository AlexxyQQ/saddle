import 'dart:convert';
import 'dart:io';

import '../../../../../config/env/app_env.dart';

class DriveClientConfig {
  const DriveClientConfig({
    required this.configured,
    required this.silentSignIn,
    this.clientId,
    this.serverClientId,
  });

  factory DriveClientConfig.platform() {
    if (!const bool.fromEnvironment('dart.library.io')) {
      return const DriveClientConfig.unavailable();
    }
    if (Platform.isAndroid) {
      return DriveClientConfig.android(webClientId: AppEnv.googleWebClientId);
    }
    if (Platform.isIOS) {
      final bundle = File(Platform.resolvedExecutable).parent.path;
      final plist = File('$bundle${Platform.pathSeparator}Info.plist');
      return DriveClientConfig.ios(
        iosClientId: AppEnv.googleIosClientId,
        infoPlist: plist.existsSync() ? plist.readAsBytesSync() : null,
      );
    }
    return const DriveClientConfig.unavailable();
  }

  factory DriveClientConfig.android({required String webClientId}) =>
      DriveClientConfig(
        configured: _clientPattern.hasMatch(webClientId),
        silentSignIn: false,
        serverClientId: webClientId,
      );

  factory DriveClientConfig.ios({
    required String iosClientId,
    required List<int>? infoPlist,
  }) {
    final prefix = _clientPattern.firstMatch(iosClientId)?.group(1);
    final scheme = prefix == null ? null : '$reversedPrefix$prefix';
    return DriveClientConfig(
      configured:
          scheme != null &&
          infoPlist != null &&
          latin1.decode(infoPlist, allowInvalid: true).contains(scheme),
      silentSignIn: true,
      clientId: iosClientId,
    );
  }

  const DriveClientConfig.unavailable()
    : configured = false,
      silentSignIn = false,
      clientId = null,
      serverClientId = null;

  static const String reversedPrefix = 'com.googleusercontent.apps.';
  static final RegExp _clientPattern = RegExp(
    r'^([A-Za-z0-9-]+)\.apps\.googleusercontent\.com$',
  );

  final bool configured;
  final bool silentSignIn;
  final String? clientId;
  final String? serverClientId;
}
