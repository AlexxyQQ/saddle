import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/entities/message_counts.dart';
import '../../../../core/services/vehicle/domain/entities/social_counts.dart';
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
    @Default(0) int whatsappMessages,
    @Default(0) int whatsappChats,
    @Default(0) int facebook,
    @Default(0) int instagram,
    @Default(0) int unreadSms,
    String? sender,
    @Default(<RideEventModel>[]) List<RideEventModel> maps,
    @Default(<RideEventModel>[]) List<RideEventModel> calls,
    RideEventModel? phone,
    RideEventModel? counts,
  }) = _RideEventModel;

  factory RideEventModel.fromJson(Map<String, dynamic> json) =>
      _$RideEventModelFromJson(json);

  static const String typeMaps = 'maps';
  static const String typeMapsRemoved = 'mapsRemoved';
  static const String typeCall = 'call';
  static const String typeCallRemoved = 'callRemoved';
  static const String typePhone = 'phone';
  static const String typeCounts = 'counts';
  static const String typeSms = 'sms';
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
    typeCounts => [_counts()],
    typeSms => [?_sms()],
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

  RideNotice _counts() => RideNotice.messageCounts(
    counts: MessageCounts(
      social: SocialCounts(
        whatsappMessages: whatsappMessages < 0 ? 0 : whatsappMessages,
        whatsappChats: whatsappChats < 0 ? 0 : whatsappChats,
        facebook: facebook < 0 ? 0 : facebook,
        instagram: instagram < 0 ? 0 : instagram,
      ),
      unreadSms: unreadSms < 0 ? 0 : unreadSms,
    ),
  );

  RideNotice? _sms() {
    final value = _blankToNull(sender)?.trim();
    return value == null ? null : RideNotice.smsReceived(sender: value);
  }

  static String? _blankToNull(String? value) =>
      value == null || value.trim().isEmpty ? null : value;

  List<RideNotice> _snapshot() {
    final steps = [for (final entry in maps) ?entry._navigation()];
    final ringingCalls = calls.where((call) => call.ringing).toList();
    final phone = this.phone;
    final counts = this.counts;
    return [
      steps.lastOrNull ?? const RideNotice.navigationEnded(),
      if (ringingCalls.lastOrNull?._call() case final ring?)
        ring
      else if (calls.lastOrNull case final call?)
        RideNotice.callActive(caller: call.callerName)
      else if (phone == null)
        const RideNotice.callEnded(),
      phone?._phone() ?? const RideNotice.phoneIdle(),
      if (counts != null) counts._counts(),
    ];
  }
}
