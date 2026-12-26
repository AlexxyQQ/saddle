import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/entities/tyre_reading.dart';

part 'tyre_status.freezed.dart';

@freezed
abstract class TyreStatus with _$TyreStatus {
  const TyreStatus._();

  const factory TyreStatus({TyreReading? front, TyreReading? rear}) =
      _TyreStatus;

  bool get hasData => front != null || rear != null;
}
