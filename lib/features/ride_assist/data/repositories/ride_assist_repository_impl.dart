import 'package:injectable/injectable.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../domain/entities/ride_notice.dart';
import '../../domain/repositories/ride_assist_repository.dart';
import '../data_sources/remote/ride_assist_platform_data_source.dart';

@LazySingleton(as: IRideAssistRepository)
class RideAssistRepositoryImpl implements IRideAssistRepository {
  const RideAssistRepositoryImpl({
    required IRideAssistPlatformDataSource platform,
  }) : _platform = platform;

  final IRideAssistPlatformDataSource _platform;

  @override
  Stream<RideNotice> notices() =>
      _platform.events().expand((event) => event.toEntity());

  @override
  ResultFuture<void> acceptCall() => guard(_platform.acceptCall);

  @override
  ResultFuture<void> endCall() => guard(_platform.endCall);

  @override
  ResultFuture<String?> lastCallNumber({required Duration within}) =>
      guard(() => _platform.lastCallNumber(within: within));

  @override
  ResultFuture<void> sendSms({required String number, required String text}) =>
      guard(() => _platform.sendSms(number: number, text: text));
}
