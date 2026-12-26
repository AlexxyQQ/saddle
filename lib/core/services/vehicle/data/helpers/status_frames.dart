import '../../domain/entities/phone_status.dart';
import '../../domain/enums/vehicle_call_state.dart';
import '../../domain/enums/vehicle_family.dart';
import '../../domain/enums/vehicle_model.dart';
import 'frame_builder.dart';
import 'frame_ids.dart';

abstract final class StatusFrames {
  static const Duration interval = Duration(seconds: 2);
  static const Set<int> _raiderCallCodes = {1, 2, 5};
  static const int findMeFrameCount = 10;
  static const int maxUnread = 255;
  static const int apacheOverspeedOff = 0xFF;
  static const List<int> disconnectTail = [0x10, 0x11, 0x12];

  static List<int> encode({
    required VehicleModel model,
    required PhoneStatus phone,
    required DateTime now,
    int? overspeedKmh,
    int temperatureC = 0,
    VehicleCallState? callState,
    bool findMe = false,
  }) {
    final call = callState ?? phone.callState;
    final signal = phone.signalLevel.clamp(0, 9) << 4;
    final netBatt = signal | batteryLevel(percent: phone.batteryPercent);
    final missed = phone.missedCalls.clamp(0, 255);
    final unread = model.capabilities.unreadCount
        ? phone.unreadMessages.clamp(0, maxUnread)
        : 0;
    final findMeFlag = findMe && model.capabilities.findMe ? 1 : 0;
    final body = switch (model.family) {
      VehicleFamily.jupiter => [
        netBatt,
        overspeedKmh ?? model.overspeedOff,
        (temperatureC + 40).clamp(-128, 127),
        0,
        ..._time(now: now),
        missed,
        phone.networkType,
        ..._date(now: now),
        0,
        0,
        findMeFlag,
      ],
      VehicleFamily.ntorq => [
        netBatt,
        overspeedKmh ?? 0xFF,
        temperatureC,
        0,
        ..._time(now: now),
        missed,
        phone.networkType,
        ..._date(now: now),
        0,
        0,
        if (model == VehicleModel.ntorqU577Base)
          0
        else ...[
          findMeFlag,
          call.code,
        ],
      ],
      VehicleFamily.smartXonnect => [
        netBatt,
        overspeedKmh ?? 120,
        0,
        2,
        ..._time(now: now),
        missed,
        0,
        ..._date(now: now),
        unread,
        0,
        0,
        0,
      ],
      VehicleFamily.n360 => [
        signal | raiderBattery(percent: phone.batteryPercent),
        overspeedKmh ?? 120,
        temperatureC.clamp(0, 127),
        2,
        ..._time(now: now),
        missed,
        phone.networkType,
        ..._date(now: now),
        unread,
        0,
        0,
        if (_raiderCallCodes.contains(call.code)) call.code else 0,
      ],
      VehicleFamily.apache => _apache(
        model: model,
        now: now,
        netBatt: netBatt,
        overspeedKmh: overspeedKmh,
        missed: missed,
        networkType: phone.networkType,
        callState: call,
      ),
      VehicleFamily.ronin => [
        signal | roninBattery(percent: phone.batteryPercent),
        overspeedKmh ?? 120,
        0,
        0,
        ..._time(now: now),
        missed,
        0,
        ..._date(now: now),
        unread,
        0,
        0,
        0,
      ],
      VehicleFamily.iqube => _iqube(
        model: model,
        now: now,
        phone: phone,
        temperatureC: temperatureC,
        callState: call,
      ),
    };
    return FrameBuilder.frame(
      start: FrameIds.start,
      did: FrameIds.status,
      payload: body,
    );
  }

  static List<int> disconnect({required VehicleModel model}) =>
      FrameBuilder.frame(
        start: FrameIds.start,
        did: FrameIds.status,
        payload: [
          if (model.family == VehicleFamily.smartXonnect) 0 else 1,
          ...List<int>.filled(13, 0),
          ...disconnectTail,
        ],
      );

  static List<int> _apache({
    required VehicleModel model,
    required DateTime now,
    required int netBatt,
    required int? overspeedKmh,
    required int missed,
    required int networkType,
    required VehicleCallState callState,
  }) {
    final legacy =
        model == VehicleModel.apacheRr310 || model == VehicleModel.apacheRtr310;
    final call = callState == VehicleCallState.idle ? 0 : callState.code;
    return [
      netBatt,
      overspeedKmh ?? (legacy ? model.overspeedOff : apacheOverspeedOff),
      0,
      if (legacy) 2 else 0,
      ..._time(now: now),
      missed,
      if (legacy) 0 else networkType,
      ..._date(now: now),
      ...switch (model) {
        VehicleModel.apacheRtr310 || VehicleModel.apacheN597 => [call, 0, 0, 0],
        VehicleModel.apacheU796 || VehicleModel.apacheU797 => [0, 0, 0, call],
        _ => const [0, 0, 0, 0],
      },
    ];
  }

  static List<int> _iqube({
    required VehicleModel model,
    required DateTime now,
    required PhoneStatus phone,
    required int temperatureC,
    required VehicleCallState callState,
  }) {
    final call = callState == VehicleCallState.idle ? 0 : callState.code;
    final tail = List<int>.filled(7, 0);
    switch (model) {
      case VehicleModel.iqubeU829:
        tail[6] = call;
      case VehicleModel.iqubeU467 ||
          VehicleModel.iqubeU546 ||
          VehicleModel.iqubeU467Plus:
        tail[0] = call;
      case _:
        break;
    }
    return [
      phone.signalLevel.clamp(0, 9) << 4 |
          iqubeBattery(percent: phone.batteryPercent),
      0x78,
      (temperatureC + 127).clamp(0, 255),
      2,
      ..._time(now: now),
      phone.missedCalls.clamp(0, 99),
      phone.networkType,
      ...tail,
    ];
  }

  static int batteryLevel({required int percent}) => switch (percent) {
    >= 0 && <= 9 => 0,
    >= 10 && <= 19 => 1,
    >= 20 && <= 39 => 2,
    >= 40 && <= 59 => 3,
    >= 60 && <= 79 => 4,
    >= 80 && <= 100 => 5,
    _ => 0,
  };

  static int raiderBattery({required int percent}) => switch (percent) {
    <= 10 => 0,
    <= 24 => 1,
    <= 49 => 2,
    <= 74 => 3,
    _ => 4,
  };

  static int roninBattery({required int percent}) => switch (percent) {
    <= 20 => 0,
    <= 40 => 1,
    <= 60 => 2,
    <= 80 => 3,
    _ => 4,
  };

  static int iqubeBattery({required int percent}) =>
      percent >= 0 && percent <= 9 ? 0 : (percent ~/ 25).clamp(0, 4);

  static int networkTypeCode({required int telephonyType}) =>
      switch (telephonyType) {
        2 || 3 || 8 || 10 || 15 || 16 => 3,
        13 => 4,
        20 => 5,
        _ => 0,
      };

  static List<int> _time({required DateTime now}) {
    final hour = now.hour % 12;
    return [
      hour == 0 ? 12 : hour,
      now.minute,
      now.second,
      if (now.hour >= 12) 1 else 0,
    ];
  }

  static List<int> _date({required DateTime now}) => [
    now.day,
    now.month,
    now.year % 100,
  ];
}
