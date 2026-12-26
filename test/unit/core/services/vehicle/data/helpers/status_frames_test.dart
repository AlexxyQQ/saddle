import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/status_frames.dart';
import 'package:saddle/core/services/vehicle/domain/entities/phone_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_call_state.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  const phone = PhoneStatus(batteryPercent: 85, signalLevel: 3, networkType: 4);
  final now = DateTime(2026, 11, 4, 21, 5, 7);

  String hex(List<int> frame) =>
      frame.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');

  List<int> status(
    VehicleModel model, {
    PhoneStatus phone = phone,
    int? overspeedKmh,
    VehicleCallState callState = VehicleCallState.idle,
    bool findMe = false,
  }) => StatusFrames.encode(
    model: model,
    phone: phone,
    now: now,
    overspeedKmh: overspeedKmh,
    temperatureC: 30,
    callState: callState,
    findMe: findMe,
  );

  test('Jupiter family status frame', () {
    expect(
      hex(status(VehicleModel.ntorqU812)),
      '5b 4a 35 78 46 00 09 05 07 01 00 04 04 0b 1a 00 00 00 00 ff',
    );
  });

  test('older Ntorq family status frame', () {
    expect(
      hex(status(VehicleModel.ntorqU577Premium)),
      '5b 4a 35 ff 1e 00 09 05 07 01 00 04 04 0b 1a 00 00 00 ff ff',
    );
    expect(
      hex(status(VehicleModel.ntorqU716)),
      '5b 4a 35 ff 1e 00 09 05 07 01 00 04 04 0b 1a 00 00 00 ff ff',
    );
  });

  test('SmartXonnect status frame for the Race XP theme', () {
    expect(
      hex(status(VehicleModel.ntorqSmartXonnect)),
      '5b 4a 35 78 00 02 09 05 07 01 00 00 04 0b 1a 00 00 00 00 ff',
    );
  });

  test('overspeed and missed calls land in the status frame', () {
    const missed = PhoneStatus(
      batteryPercent: 85,
      signalLevel: 3,
      networkType: 4,
      missedCalls: 3,
    );
    final jupiter = status(
      VehicleModel.ntorqU812,
      phone: missed,
      overspeedKmh: 80,
    );
    expect(jupiter[3], 80);
    expect(jupiter[10], 3);
    final ntorq = status(
      VehicleModel.ntorqU577Premium,
      phone: missed,
      overspeedKmh: 80,
    );
    expect(ntorq[3], 80);
    expect(ntorq[10], 3);
    expect(status(VehicleModel.ntorqU577Premium)[3], 0xFF);
  });

  test('Raider status frame and call codes', () {
    expect(
      hex(status(VehicleModel.raider)),
      '5b 4a 34 78 1e 02 09 05 07 01 00 04 04 0b 1a 00 00 00 00 ff',
    );
    expect(
      status(VehicleModel.raider, callState: VehicleCallState.ended)[18],
      5,
    );
    expect(
      status(VehicleModel.raider, callState: VehicleCallState.ringing)[18],
      0,
    );
    expect(
      [
        0,
        10,
        11,
        24,
        25,
        49,
        50,
        74,
        75,
      ].map((percent) => StatusFrames.raiderBattery(percent: percent)),
      [0, 0, 1, 1, 2, 2, 3, 3, 4],
    );
  });

  test('Apache status frames', () {
    expect(
      hex(status(VehicleModel.apacheU796)),
      '5b 4a 35 ff 00 00 09 05 07 01 00 04 04 0b 1a 00 00 00 00 ff',
    );
    expect(
      hex(status(VehicleModel.apacheRr310)),
      '5b 4a 35 78 00 02 09 05 07 01 00 00 04 0b 1a 00 00 00 00 ff',
    );
    expect(
      hex(
        status(VehicleModel.apacheRtr310, callState: VehicleCallState.accepted),
      ),
      '5b 4a 35 78 00 02 09 05 07 01 00 00 04 0b 1a 01 00 00 00 ff',
    );
    expect(
      status(VehicleModel.apacheU797, callState: VehicleCallState.accepted)[18],
      1,
    );
    expect(
      status(VehicleModel.apacheN597, callState: VehicleCallState.accepted)[15],
      1,
    );
  });

  test('Ronin status frame', () {
    expect(
      hex(status(VehicleModel.ronin)),
      '5b 4a 34 78 00 00 09 05 07 01 00 00 04 0b 1a 00 00 00 00 ff',
    );
    expect(
      [
        20,
        40,
        60,
        80,
        81,
      ].map((percent) => StatusFrames.roninBattery(percent: percent)),
      [0, 1, 2, 3, 4],
    );
  });

  test('Zest sends 70 when the overspeed alert is off', () {
    expect(status(VehicleModel.zestU714)[3], 70);
    expect(status(VehicleModel.jupiterU745)[3], 120);
  });

  test('find my vehicle on every Jupiter family model that sets it', () {
    for (final model in [
      VehicleModel.jupiterU279,
      VehicleModel.jupiterU566,
      VehicleModel.jupiterU745,
      VehicleModel.zestU714,
      VehicleModel.ntorqU812,
    ]) {
      expect(status(model, findMe: true)[17], 1, reason: model.name);
      expect(status(model)[17], 0, reason: model.name);
    }
    for (final model in [
      VehicleModel.ntorqU716,
      VehicleModel.ntorqU577Premium,
      VehicleModel.ntorqSmartXonnect,
      VehicleModel.apacheRr310,
      VehicleModel.raider,
    ]) {
      expect(status(model, findMe: true)[17], 0, reason: model.name);
    }
  });

  test('iQube status tails', () {
    expect(
      hex(
        status(
          VehicleModel.iqubeU467Plus,
          callState: VehicleCallState.accepted,
        ),
      ),
      '5b 4a 33 78 9d 02 09 05 07 01 00 04 01 00 00 00 00 00 00 ff',
    );
    expect(
      hex(status(VehicleModel.iqubeU829, callState: VehicleCallState.accepted)),
      '5b 4a 33 78 9d 02 09 05 07 01 00 04 00 00 00 00 00 00 01 ff',
    );
    expect(
      hex(status(VehicleModel.iqubeU347, callState: VehicleCallState.accepted)),
      '5b 4a 33 78 9d 02 09 05 07 01 00 04 00 00 00 00 00 00 00 ff',
    );
    expect(
      [
        0,
        9,
        25,
        99,
        100,
      ].map((percent) => StatusFrames.iqubeBattery(percent: percent)),
      [0, 0, 1, 3, 4],
    );
  });

  test('midnight and noon use the 12 hour clock', () {
    final midnight = StatusFrames.encode(
      model: VehicleModel.ntorqSmartXonnect,
      phone: const PhoneStatus(),
      now: DateTime(2026),
    );
    expect(midnight.sublist(6, 10), [12, 0, 0, 0]);
    final noon = StatusFrames.encode(
      model: VehicleModel.ntorqSmartXonnect,
      phone: const PhoneStatus(),
      now: DateTime(2026, 1, 1, 12),
    );
    expect(noon.sublist(6, 10), [12, 0, 0, 1]);
  });

  test('battery levels and network codes match the stock tables', () {
    expect(
      [
        0,
        9,
        10,
        19,
        20,
        39,
        40,
        59,
        60,
        79,
        80,
        100,
        101,
      ].map((percent) => StatusFrames.batteryLevel(percent: percent)),
      [0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 0],
    );
    expect(
      [
        2,
        3,
        8,
        10,
        15,
        16,
        13,
        20,
        0,
        1,
      ].map((type) => StatusFrames.networkTypeCode(telephonyType: type)),
      [3, 3, 3, 3, 3, 3, 4, 5, 0, 0],
    );
  });

  group('AM and PM', () {
    final models = [
      VehicleModel.ntorqU812,
      VehicleModel.ntorqU716,
      VehicleModel.ntorqU577Premium,
      VehicleModel.ntorqSmartXonnect,
      VehicleModel.raider,
      VehicleModel.ronin,
      VehicleModel.apacheU796,
      VehicleModel.apacheRr310,
      VehicleModel.iqubeU829,
    ];

    test('AM is 0 and PM is 1 for every family', () {
      for (final model in models) {
        final am = StatusFrames.encode(
          model: model,
          phone: phone,
          now: DateTime(2026, 11, 4, 9, 5, 7),
        );
        expect(am[9], 0, reason: model.name);
        expect(status(model)[9], 1, reason: model.name);
      }
    });

    test('noon is PM and midnight is AM', () {
      for (final model in models) {
        expect(
          StatusFrames.encode(
            model: model,
            phone: phone,
            now: DateTime(2026, 11, 4, 12),
          )[9],
          1,
          reason: model.name,
        );
        expect(
          StatusFrames.encode(
            model: model,
            phone: phone,
            now: DateTime(2026, 11, 4),
          )[9],
          0,
          reason: model.name,
        );
      }
    });
  });

  group('overspeed off', () {
    test('non-310 Apaches send 0xFF, the 310s and others 120', () {
      expect(status(VehicleModel.apacheU796)[3], 0xFF);
      expect(status(VehicleModel.apacheU797)[3], 0xFF);
      expect(status(VehicleModel.apacheN597)[3], 0xFF);
      expect(status(VehicleModel.apacheU449)[3], 0xFF);
      expect(status(VehicleModel.apacheRr310)[3], 120);
      expect(status(VehicleModel.apacheRtr310)[3], 120);
      expect(status(VehicleModel.jupiterU408)[3], 120);
    });

    test('a set limit is always sent', () {
      expect(status(VehicleModel.apacheU796, overspeedKmh: 80)[3], 80);
    });
  });

  group('unread messages', () {
    const unread = PhoneStatus(
      batteryPercent: 85,
      signalLevel: 3,
      networkType: 4,
      unreadMessages: 5,
    );

    test('SmartXonnect, Raider and Ronin carry the count in byte 15', () {
      for (final model in [
        VehicleModel.ntorqSmartXonnect,
        VehicleModel.raider,
        VehicleModel.ronin,
      ]) {
        expect(status(model, phone: unread)[15], 5, reason: model.name);
        expect(status(model)[15], 0, reason: model.name);
      }
    });

    test('the count is held to a byte', () {
      const many = PhoneStatus(unreadMessages: 300);
      expect(status(VehicleModel.raider, phone: many)[15], 255);
    });

    test('other models ignore it', () {
      for (final model in [
        VehicleModel.ntorqU812,
        VehicleModel.apacheRr310,
        VehicleModel.iqubeU829,
      ]) {
        expect(status(model, phone: unread)[15], status(model)[15]);
      }
    });
  });

  group('disconnect frame', () {
    test('SmartXonnect sends 0 in byte 2, the rest 1', () {
      expect(
        hex(StatusFrames.disconnect(model: VehicleModel.ntorqSmartXonnect)),
        '5b 4a 00 00 00 00 00 00 00 00 00 00 00 00 00 00 10 11 12 ff',
      );
      expect(
        hex(StatusFrames.disconnect(model: VehicleModel.raider)),
        '5b 4a 01 00 00 00 00 00 00 00 00 00 00 00 00 00 10 11 12 ff',
      );
    });

    test('only the observed models can send it', () {
      final models = VehicleModel.values.where(
        (m) => m.capabilities.disconnectFrame,
      );
      expect(models.toSet(), {
        VehicleModel.ntorqSmartXonnect,
        VehicleModel.jupiterU408,
        VehicleModel.jupiterU532,
        VehicleModel.raider,
        VehicleModel.ronin,
        VehicleModel.apacheRr310,
        VehicleModel.apacheRtr310,
      });
    });
  });
}
