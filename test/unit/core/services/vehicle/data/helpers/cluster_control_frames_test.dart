import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/cluster_control_frames.dart';
import 'package:saddle/core/services/vehicle/domain/enums/ancs_command.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  final now = DateTime(2026, 11, 4, 21, 5, 7);

  String hex(List<int>? frame) =>
      frame!.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');

  List<int>? brightness(
    VehicleModel model, {
    int level = 3,
    bool cutoff = true,
  }) => ClusterControlFrames.brightness(
    model: model,
    level: level,
    autoTurnSignalCutoff: cutoff,
    now: now,
  );

  group('brightness', () {
    test('the default layout carries level, cutoff and the date', () {
      expect(
        hex(brightness(VehicleModel.ntorqU812)),
        '5a f1 03 09 00 02 01 00 00 04 0a ea 01 01 00 00 00 00 00 ff',
      );
      expect(brightness(VehicleModel.ntorqU812, cutoff: false)![6], 0);
    });

    test('U716 and U577 send their own level codes', () {
      List<int> levels(VehicleModel model) => [
        for (var level = 1; level <= 5; level++)
          brightness(model, level: level)![2],
      ];
      expect(levels(VehicleModel.ntorqU812), [1, 2, 3, 4, 5]);
      expect(levels(VehicleModel.ntorqU716), [2, 4, 6, 8, 10]);
      expect(levels(VehicleModel.ntorqU577Premium), [3, 4, 6, 8, 10]);
      expect(levels(VehicleModel.ntorqU577Base), [3, 4, 6, 8, 10]);
    });

    test('the U566 and Apache differ in bytes 3 and 5', () {
      final u566 = brightness(VehicleModel.jupiterU566)!;
      expect([u566[3], u566[5]], [7, 0]);
      for (final model in [VehicleModel.apacheU796, VehicleModel.apacheRr310]) {
        final frame = brightness(model)!;
        expect([frame[3], frame[5]], [5, 2], reason: model.name);
      }
    });

    test('the level is held between 1 and 5', () {
      expect(brightness(VehicleModel.ntorqU812, level: 0)![2], 1);
      expect(brightness(VehicleModel.ntorqU812, level: 9)![2], 5);
    });

    test('models without the layout get nothing', () {
      for (final model in [
        VehicleModel.raider,
        VehicleModel.ronin,
        VehicleModel.ntorqSmartXonnect,
        VehicleModel.apacheU449,
        VehicleModel.iqubeU829,
      ]) {
        expect(brightness(model), isNull, reason: model.name);
      }
    });
  });

  group('ANCS', () {
    List<int>? ancs(
      VehicleModel model, {
      AncsCommand command = AncsCommand.normal,
      int level = 2,
    }) =>
        ClusterControlFrames.ancs(model: model, level: level, command: command);

    test('U577 Premium and Base carry the command in byte 14', () {
      expect(
        hex(ancs(VehicleModel.ntorqU577Premium)),
        '5a f1 04 00 00 00 00 00 00 00 00 00 01 01 01 00 00 00 00 ff',
      );
      expect(
        ancs(VehicleModel.ntorqU577Base, command: AncsCommand.lastCaller)![14],
        2,
      );
    });

    test('nothing for any other model', () {
      for (final model in VehicleModel.values.where(
        (m) =>
            m != VehicleModel.ntorqU577Base &&
            m != VehicleModel.ntorqU577Premium,
      )) {
        expect(ancs(model), isNull, reason: model.name);
      }
    });
  });
}
