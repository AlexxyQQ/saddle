import 'dart:async';

import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/garage_store.dart';

class FakeGarageStore extends Fake implements IGarageStore {
  FakeGarageStore({String? selected})
    : current = Garage(selectedAddress: selected);

  final _changes = StreamController<Garage>.broadcast(sync: true);

  @override
  Garage current;

  @override
  Stream<Garage> get changes => _changes.stream;

  final learned = <String, double?>{};

  @override
  Future<void> setLearnedKmpl({
    required String address,
    required double? kmpl,
  }) async {
    learned[address] = kmpl;
    current = current.copyWith(
      bikes: [
        for (final bike in current.bikes)
          if (bike.address == address)
            bike.copyWith(profile: bike.profile.copyWith(learnedKmpl: kmpl))
          else
            bike,
      ],
    );
    _changes.add(current);
  }

  final anchors = <({String address, int? odometerTenths, double? litres})>[];
  bool failAnchors = false;

  @override
  Future<void> setFuelAnchor({
    required String address,
    required int? odometerTenths,
    required double? litres,
  }) async {
    if (failAnchors) {
      throw StateError('garage');
    }
    anchors.add((
      address: address,
      odometerTenths: odometerTenths,
      litres: litres,
    ));
    current = current.copyWith(
      bikes: [
        for (final bike in current.bikes)
          if (bike.address == address)
            bike.copyWith(
              profile: bike.profile.copyWith(
                fuelAnchorOdometerTenths: odometerTenths,
                fuelAnchorLitres: litres,
              ),
            )
          else
            bike,
      ],
    );
    _changes.add(current);
  }

  final profiles = <String, VehicleProfile>{};

  @override
  Future<void> updateProfile({
    required String address,
    required VehicleProfile profile,
  }) async {
    profiles[address] = profile;
    current = current.copyWith(
      bikes: [
        for (final bike in current.bikes)
          if (bike.address == address)
            bike.copyWith(profile: profile)
          else
            bike,
      ],
    );
    _changes.add(current);
  }

  @override
  Future<void> select({required String address}) async {
    current = current.copyWith(selectedAddress: address);
    _changes.add(current);
  }
}
