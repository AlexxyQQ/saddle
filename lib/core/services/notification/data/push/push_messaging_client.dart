import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:injectable/injectable.dart';

import '../../../firebase/firebase_setup.dart';

abstract interface class IPushMessagingClient {
  Future<String?> getToken();

  Future<void> deleteToken();

  Future<bool> requestPermission();

  Stream<RemoteMessage> get onMessage;

  Stream<String> get onTokenRefresh;

  void registerBackgroundHandler({required BackgroundMessageHandler handler});
}

@LazySingleton(as: IPushMessagingClient)
class FirebasePushMessagingClient implements IPushMessagingClient {
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Future<String?> getToken() async =>
      FirebaseSetup.isReady ? _messaging.getToken() : null;

  @override
  Future<void> deleteToken() async {
    if (FirebaseSetup.isReady) {
      await _messaging.deleteToken();
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!FirebaseSetup.isReady) {
      return false;
    }
    final settings = await _messaging.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Stream<RemoteMessage> get onMessage => FirebaseSetup.isReady
      ? FirebaseMessaging.onMessage
      : const Stream<RemoteMessage>.empty();

  @override
  Stream<String> get onTokenRefresh => FirebaseSetup.isReady
      ? _messaging.onTokenRefresh
      : const Stream<String>.empty();

  @override
  void registerBackgroundHandler({required BackgroundMessageHandler handler}) {
    if (FirebaseSetup.isReady) {
      FirebaseMessaging.onBackgroundMessage(handler);
    }
  }
}
