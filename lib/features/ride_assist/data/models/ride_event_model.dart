import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/ride_notice.dart';
import '../helpers/call_notice.dart';
import '../helpers/maneuver_icon.dart';
import '../helpers/maps_notification_parser.dart';

part 'ride_event_model.freezed.dart';
part 'ride_event_model.g.dart';

@freezed
abstract class RideEventModel with _$RideEventModel {
  const RideEventModel._();

  const factory RideEventModel({
    required String type,
    String? key,
    String? title,
    String? text,
    String? subText,
    String? maneuverIcon,
    String? person,
    @Default(-1) int callType,
    @Default(false) bool fullScreen,
    @Default(0) int flags,
    @Default(false) bool callsLeft,
    String? state,
    String? number,
    String? name,
    @Default(false) bool outgoing,
    @Default(<RideEventModel>[]) List<RideEventModel> maps,
    @Default(<RideEventModel>[]) List<RideEventModel> calls,
    RideEventModel? phone,
  }) = _RideEventModel;

  factory RideEventModel.fromJson(Map<String, dynamic> json) =>
      _$RideEventModelFromJson(json);

  static const String typeMaps = 'maps';
  static const String typeMapsRemoved = 'mapsRemoved';
  static const String typeCall = 'call';
  static const String typeCallRemoved = 'callRemoved';
  static const String typePhone = 'phone';
  static const String typeSnapshot = 'snapshot';
  static const String stateRinging = 'ringing';
  static const String stateOffhook = 'offhook';

  List<RideNotice> toEntity() => switch (type) {
    typeMaps => [?_navigation()],
    typeMapsRemoved => [
      if (key case final key?) RideNotice.navigationRemoved(key: key),
    ],
    typeCall => [?_call()],
    typeCallRemoved => [if (!callsLeft) const RideNotice.callEnded()],
    typePhone => [_phone()],
    typeSnapshot => _snapshot(),
    _ => const [],
  };

  RideNotice? _navigation() {
    final key = this.key;
    if (key == null) {
      return null;
    }
    final step = MapsNotificationParser.parse(
      title: title,
      text: text,
      subText: subText,
      iconManeuver: ManeuverIcon.maneuverOf(entry: maneuverIcon),
    );
    return step == null ? null : RideNotice.navigation(key: key, step: step);
  }

  bool get ringing => CallNotice.isRinging(
    callType: callType,
    fullScreen: fullScreen,
    flags: flags,
  );

  String? get callerName =>
      CallNotice.callerName(title: title, person: person, text: text);

  RideNotice? _call() {
    final caller = callerName;
    if (!ringing) {
      return RideNotice.callActive(caller: caller);
    }
    return caller == null ? null : RideNotice.incomingCall(caller: caller);
  }

  RideNotice _phone() => switch (state) {
    stateRinging => RideNotice.phoneRinging(
      number: _blankToNull(number),
      name: _blankToNull(name),
    ),
    stateOffhook => RideNotice.phoneOffhook(
      number: _blankToNull(number),
      name: _blankToNull(name),
      outgoing: outgoing,
    ),
    _ => const RideNotice.phoneIdle(),
  };

  static String? _blankToNull(String? value) =>
      value == null || value.trim().isEmpty ? null : value;

  List<RideNotice> _snapshot() {
    final steps = [for (final entry in maps) ?entry._navigation()];
    final ringingCalls = calls.where((call) => call.ringing).toList();
    final phone = this.phone;
    return [
      steps.lastOrNull ?? const RideNotice.navigationEnded(),
      if (ringingCalls.lastOrNull?._call() case final ring?)
        ring
      else if (calls.lastOrNull case final call?)
        RideNotice.callActive(caller: call.callerName)
      else if (phone == null)
        const RideNotice.callEnded(),
      phone?._phone() ?? const RideNotice.phoneIdle(),
    ];
  }
}
