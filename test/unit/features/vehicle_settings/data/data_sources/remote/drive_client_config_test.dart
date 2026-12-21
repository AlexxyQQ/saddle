import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/remote/drive_client_config.dart';

void main() {
  const client = '123-abc.apps.googleusercontent.com';

  test('Android needs a web client id', () {
    expect(DriveClientConfig.android(webClientId: '').configured, isFalse);
    final config = DriveClientConfig.android(webClientId: client);
    expect(config.configured, isTrue);
    expect(config.serverClientId, client);
  });

  test('iOS needs the matching callback scheme in Info.plist', () {
    final built = utf8.encode('com.googleusercontent.apps.123-abc');
    final placeholder = utf8.encode(
      'com.googleusercontent.apps.saddle-unconfigured',
    );

    expect(
      DriveClientConfig.ios(iosClientId: client, infoPlist: built).configured,
      isTrue,
    );
    expect(
      DriveClientConfig.ios(
        iosClientId: client,
        infoPlist: placeholder,
      ).configured,
      isFalse,
    );
    expect(
      DriveClientConfig.ios(iosClientId: '', infoPlist: built).configured,
      isFalse,
    );
  });
}
