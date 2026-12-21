import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/error/typedef.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage_bike.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/garage_store.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/features/vehicle_search/domain/entities/vehicle_search_notice.dart';
import 'package:saddle/features/vehicle_search/domain/enums/vehicle_search_signal.dart';
import 'package:saddle/features/vehicle_search/domain/repositories/vehicle_search_repository.dart';

class SearchLink extends Fake implements IVehicleLink {
  final statuses = StreamController<VehicleLinkStatus>.broadcast(sync: true);
  final connects = <PairedVehicle>[];
  VehicleLinkStatus linkStatus = VehicleLinkStatus.disconnected;
  Exception? connectError;
  int disconnects = 0;
  int redials = 0;

  void setStatus(VehicleLinkStatus status) {
    linkStatus = status;
    statuses.add(status);
  }

  @override
  VehicleLinkStatus get currentStatus => linkStatus;

  @override
  Stream<VehicleLinkStatus> get status => statuses.stream;

  @override
  Future<void> connect({required PairedVehicle vehicle}) async {
    connects.add(vehicle);
    if (connectError case final error?) {
      throw error;
    }
    setStatus(VehicleLinkStatus.connecting);
  }

  @override
  Future<void> disconnect() async {
    disconnects++;
    setStatus(VehicleLinkStatus.disconnected);
  }

  @override
  Future<void> redialNow() async => redials++;
}

class SearchGarage extends Fake implements IGarageStore {
  SearchGarage({List<String> addresses = const [], String? selected})
    : current = Garage(
        bikes: [
          for (final address in addresses)
            GarageBike(
              address: address,
              name: 'Bike $address',
              added: DateTime(2026),
            ),
        ],
        selectedAddress: selected,
      );

  final _changes = StreamController<Garage>.broadcast(sync: true);

  @override
  Garage current;

  @override
  Stream<Garage> get changes => _changes.stream;

  void selectBike(String? address) {
    current = current.copyWith(selectedAddress: address);
    _changes.add(current);
  }
}

class SearchRepository implements IVehicleSearchRepository {
  SearchRepository({this.enabled = true});

  final _enabled = StreamController<bool>.broadcast(sync: true);
  final _signals = StreamController<VehicleSearchSignal>.broadcast(sync: true);
  final published = <VehicleSearchNotice>[];
  bool enabled;
  bool stopRequested = false;
  int stopRequestsTaken = 0;
  Failure? saveFailure;

  void signal(VehicleSearchSignal signal) => _signals.add(signal);

  void setEnabledExternally(bool value) {
    enabled = value;
    _enabled.add(value);
  }

  @override
  Stream<bool> watchEnabled() => Stream.multi((controller) {
    controller
      ..add(enabled)
      ..onCancel = _enabled.stream.listen(controller.add).cancel;
  });

  @override
  ResultFuture<void> setEnabled({required bool enabled}) async {
    if (saveFailure case final failure?) {
      return Left(failure);
    }
    setEnabledExternally(enabled);
    return const Right(null);
  }

  @override
  ResultFuture<bool> publish({required VehicleSearchNotice notice}) async {
    published.add(notice);
    return const Right(true);
  }

  @override
  ResultFuture<bool> takeStopRequest() async {
    stopRequestsTaken++;
    final requested = stopRequested;
    stopRequested = false;
    return Right(requested);
  }

  @override
  Stream<VehicleSearchSignal> signals() => _signals.stream;
}
