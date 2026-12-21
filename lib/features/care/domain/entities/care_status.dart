import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/care_urgency.dart';
import 'care_record.dart';

part 'care_status.freezed.dart';

@freezed
abstract class CareStatus with _$CareStatus {
  const CareStatus._();

  const factory CareStatus({
    required CareRecord record,
    required CareUrgency urgency,
    int? kmLeft,
    int? daysLeft,
  }) = _CareStatus;

  String get displayText {
    final km = kmLeft;
    final days = daysLeft;
    final left = km != null
        ? (km < 0 ? 'OVERDUE' : 'IN $km KM')
        : days != null
        ? (days < 0 ? 'EXPIRED' : 'IN $days D')
        : 'DUE';
    return '${record.item.displayName} $left';
  }
}
