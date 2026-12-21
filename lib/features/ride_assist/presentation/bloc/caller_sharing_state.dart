import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../domain/enums/caller_sharing_status.dart';
import '../enums/caller_sharing_status_content.dart';

part 'caller_sharing_state.freezed.dart';

@freezed
abstract class CallerSharingState with _$CallerSharingState {
  const factory CallerSharingState({
    @Default(CallerSharingStatus.off) CallerSharingStatus status,
    @Default(false) bool saving,
    Failure? failure,
  }) = _CallerSharingState;

  const CallerSharingState._();

  bool get enabled => status.enabled;

  String get hint => failure?.displayText ?? status.hint;
}
