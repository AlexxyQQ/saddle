import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_family.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_nav_layout.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_series.dart';

void main() {
  List<int> bytes(String hex) =>
      hex.split(' ').map((s) => int.parse(s, radix: 16)).toList();

  test('capability defaults follow the family', () {
    final sx = VehicleModel.ntorqSmartXonnect.capabilities;
    expect(sx.music, isFalse);
    expect(sx.weather, isFalse);
    expect(sx.location, isTrue);
    expect(sx.smsSender, isTrue);
    expect(sx.birthday, isTrue);
    final ju = VehicleModel.ntorqU812.capabilities;
    expect(ju.music, isTrue);
    expect(ju.weather, isTrue);
    expect(ju.socialCounts, isTrue);
    expect(ju.smsSender, isFalse);
    expect(VehicleModel.ntorqU577Premium.hasTft, isTrue);
    expect(VehicleModel.ntorqU577Base.hasTft, isFalse);
    expect(VehicleModel.ntorqU716.capabilities.location, isFalse);
    for (final model in VehicleModel.values) {
      expect(!model.capabilities.fuel, model.capabilities.battery);
      expect(model.capabilities.battery, model.ev);
    }
  });

  test('find my vehicle exists on the Jupiter family models that set it', () {
    expect(
      VehicleModel.values.where((model) => model.capabilities.findMe).toSet(),
      {
        VehicleModel.jupiterU279,
        VehicleModel.jupiterU566,
        VehicleModel.jupiterU745,
        VehicleModel.zestU714,
        VehicleModel.ntorqU812,
      },
    );
  });

  test('navigation layout follows the family', () {
    expect(
      VehicleModel.ntorqSmartXonnect.capabilities.navigation,
      VehicleNavLayout.smartXonnect,
    );
    expect(
      VehicleModel.raider.capabilities.navigation,
      VehicleNavLayout.smartXonnect,
    );
    expect(
      VehicleModel.apacheU449.capabilities.navigation,
      VehicleNavLayout.apache,
    );
    expect(VehicleModel.ronin.capabilities.navigation, VehicleNavLayout.ronin);
    expect(
      VehicleModel.ntorqU812.capabilities.navigation,
      VehicleNavLayout.standard,
    );
    expect(
      VehicleNavLayout.smartXonnect.resend,
      const Duration(milliseconds: 2200),
    );
    expect(VehicleNavLayout.standard.resend, const Duration(seconds: 2));
    expect(
      VehicleNavLayout.standard.frameGap,
      const Duration(milliseconds: 400),
    );
  });

  test('only Ntorq models are detected', () {
    for (final frame in [
      [0x5A, 0x16],
      [0x5B, 0x42],
      [0x5A, 0x6B],
      [0x5A, 0x29],
    ]) {
      expect(VehicleModel.detect(frame: frame)!.isNtorq, isTrue);
    }
  });

  test('older Ntorq displays are detected from music or Wi-Fi frames', () {
    expect(
      VehicleModel.detect(frame: [0x5A, 0x6B, 1]),
      VehicleModel.ntorqU577Premium,
    );
    expect(
      VehicleModel.detect(frame: [0x5A, 0x29, 1]),
      VehicleModel.ntorqU577Premium,
    );
    expect(VehicleModel.detect(frame: [0x5A, 0x10, 1]), isNull);
    expect(VehicleModel.detect(frame: [0x5A]), isNull);
  });

  test('the SmartXonnect LCD is detected from race stats or its MAC', () {
    expect(
      VehicleModel.detect(
        frame: bytes(
          '5a 16 00 00 00 00 07 17 1e 00 45 00 00 42 96 23 00 00 00 ff',
        ),
      ),
      VehicleModel.ntorqSmartXonnect,
    );
    expect(
      VehicleModel.detect(
        frame: bytes(
          '5b 42 00 00 00 00 00 00 a4 b0 f5 3a 2b b8 00 00 00 00 00 ff',
        ),
      ),
      VehicleModel.ntorqSmartXonnect,
    );
    expect(
      VehicleModel.detect(
        frame: bytes(
          '5a 10 00 00 07 f5 05 00 00 00 09 69 00 00 00 00 00 00 00 ff',
        ),
      ),
      isNull,
    );
  });

  test('resolve keeps the SmartXonnect rule for Ntorq picks', () {
    const sx = VehicleModel.ntorqSmartXonnect;
    expect(
      VehicleModel.resolve(picked: null, detected: null),
      VehicleModel.fallback,
    );
    expect(VehicleModel.resolve(picked: null, detected: sx), sx);
    expect(
      VehicleModel.resolve(picked: VehicleModel.ntorqU812, detected: sx),
      sx,
    );
    expect(
      VehicleModel.resolve(
        picked: VehicleModel.ntorqU716,
        detected: VehicleModel.ntorqU577Premium,
      ),
      VehicleModel.ntorqU716,
    );
  });

  test('a Raider pick is never overridden by detection', () {
    expect(
      VehicleModel.resolve(
        picked: VehicleModel.raider,
        detected: VehicleModel.ntorqSmartXonnect,
      ),
      VehicleModel.raider,
    );
    expect(
      VehicleModel.resolve(
        picked: VehicleModel.raider,
        detected: VehicleModel.ntorqU577Premium,
      ),
      VehicleModel.raider,
    );
  });

  test('link options per model', () {
    for (final model in VehicleModel.values.where((m) => m.isNtorq)) {
      expect(model.mtu, 512, reason: model.name);
    }
    expect(VehicleModel.jupiterU566.mtu, 515);
    expect(VehicleModel.ronin.mtu, isNull);
    expect(VehicleModel.raider.mtu, 137);
  });

  test('only U716 and U577 premium Ntorqs use frame XOR', () {
    for (final model in VehicleModel.values.where(
      (m) =>
          m.isNtorq &&
          m != VehicleModel.ntorqU716 &&
          m != VehicleModel.ntorqU577Premium,
    )) {
      expect(model.txXor, isNull, reason: model.name);
      expect(model.rxXor, isNull, reason: model.name);
    }
    expect(VehicleModel.ntorqU716.txXor, 0xEB);
    expect(VehicleModel.ntorqU716.rxXor, isNull);
  });

  test('every model has a series and the series list them all', () {
    expect(
      VehicleModel.values
          .where((m) => m.name.startsWith('ntorq'))
          .every((m) => m.series == VehicleSeries.ntorq),
      isTrue,
    );
    expect(VehicleModel.zestU714.series, VehicleSeries.jupiter);
    expect(
      VehicleSeries.values.expand((series) => series.models).toSet(),
      VehicleModel.values.toSet(),
    );
  });

  test('gauge sizes follow the manuals', () {
    expect(VehicleModel.ntorqSmartXonnect.fuelGaugeBars, 5);
    expect(VehicleModel.ntorqU812.fuelGaugeBars, 5);
    expect(VehicleModel.ntorqU577Premium.fuelGaugeBars, 6);
    expect(VehicleModel.jupiterU408.fuelGaugeBars, 6);
    expect(VehicleModel.apacheU449.fuelGaugeBars, 8);
    expect(VehicleModel.raider.fuelGaugeBars, 5);
  });

  group('fuel gauge codes', () {
    final sizes = {
      for (final model in VehicleModel.values) model.fuelGaugeBars: model,
    };

    test('cover every gauge size', () {
      expect(sizes.keys.toSet(), {5, 6, 8});
    });

    for (final MapEntry(key: gauge, value: model) in sizes.entries) {
      test('a $gauge bar gauge shows each lit step', () {
        for (var step = 0; step <= gauge; step++) {
          expect(model.gaugeBars(step: step), step);
        }
      });

      test('a $gauge bar gauge reads one step past full as full', () {
        expect(model.gaugeBars(step: gauge + 1), gauge);
      });

      test('a $gauge bar gauge reads any higher code as empty', () {
        for (final step in [
          for (var code = gauge + 2; code <= 15; code++) code,
          0x35,
          0xFF,
        ]) {
          expect(model.gaugeBars(step: step), 0, reason: 'step $step');
        }
      });

      test('a $gauge bar gauge rejects a negative step', () {
        expect(model.gaugeBars(step: -1), isNull);
      });
    }
  });

  test('overspeed off value and fuel percent displays', () {
    expect(VehicleModel.zestU714.overspeedOff, 70);
    expect(VehicleModel.jupiterU745.overspeedOff, 120);
    expect(VehicleModel.values.where((m) => m.fuelPercent).toSet(), {
      VehicleModel.ronin,
      VehicleModel.apacheRr310,
      VehicleModel.apacheRtr310,
    });
    expect(VehicleModel.ronin.family, VehicleFamily.ronin);
  });

  test('capability flags follow the observed layouts', () {
    List<VehicleModel> with_(bool Function(VehicleModel) test) =>
        VehicleModel.values.where(test).toList();
    expect(with_((m) => m.capabilities.tyrePressure).toSet(), {
      VehicleModel.apacheRr310,
      VehicleModel.apacheRtr310,
    });
    expect(with_((m) => m.capabilities.ancsControl).toSet(), {
      VehicleModel.ntorqU577Base,
      VehicleModel.ntorqU577Premium,
    });
    expect(
      with_((m) => m.capabilities.unreadCount).toSet(),
      with_((m) => m.capabilities.smsSender).toSet(),
    );
    expect(VehicleModel.raider.capabilities.warningLamps, isTrue);
    expect(VehicleModel.ntorqU812.capabilities.warningLamps, isFalse);
    expect(VehicleModel.ntorqU458.capabilities.findMe, isFalse);
    expect(VehicleModel.ntorqU377.capabilities.findMe, isFalse);
    expect(VehicleModel.iqubeU829.capabilities.brightness, isFalse);
    expect(VehicleModel.raider.capabilities.brightness, isFalse);
  });

  test('throttle divisor follows the parsers', () {
    expect(VehicleModel.apacheRr310.throttleDivisor, 1);
    expect(VehicleModel.raider.throttleDivisor, 2);
    expect(VehicleModel.ntorqU812.throttleDivisor, 2);
    expect(VehicleModel.apacheU796.throttleDivisor, isNull);
    expect(VehicleModel.iqubeU829.throttleDivisor, isNull);
  });
}
