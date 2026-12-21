import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/service_due_by.dart';
import '../enums/service_kind.dart';
import '../enums/service_status.dart';
import '../enums/service_work.dart';

part 'service_entry.freezed.dart';

@freezed
abstract class ServiceEntry with _$ServiceEntry {
  const factory ServiceEntry({
    required ServiceKind kind,
    required int sequence,
    required ServiceStatus status,
    required List<ServiceWork> work,
    @Default(0.0) double progress,
    @Default(false) bool isNext,
    int? dueKm,
    DateTime? dueDate,
    int? kmLeft,
    int? daysLeft,
    ServiceDueBy? dueBy,
    int? doneOdometerKm,
    DateTime? doneDate,
  }) = _ServiceEntry;
}
