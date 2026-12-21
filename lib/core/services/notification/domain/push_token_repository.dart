import '../../../error/typedef.dart';

abstract interface class IPushTokenRepository {
  ResultFuture<void> register({required String token});

  ResultFuture<void> unregister({required String token});
}
