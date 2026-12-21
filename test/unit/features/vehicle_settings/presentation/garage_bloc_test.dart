import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage_bike.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/remove_bike_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/rename_bike_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/select_bike_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/update_bike_profile_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/watch_garage_use_case.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/garage_bloc.dart';
import 'package:saddle/features/vehicle_settings/presentation/enums/profile_save_status.dart';

import '../../../../widget/helpers/test_app.dart';

class _Watch extends Mock implements WatchGarageUseCase {}

class _Select extends Mock implements SelectBikeUseCase {}

class _Rename extends Mock implements RenameBikeUseCase {}

class _Remove extends Mock implements RemoveBikeUseCase {}

class _UpdateProfile extends Mock implements UpdateBikeProfileUseCase {}

const _failure = Failure(messageKey: 'error.key', type: FailureType.storage);

void main() {
  setUpAll(() {
    loadTestTranslations();
    registerFallbackValue(const VehicleProfile());
  });

  final comet = GarageBike(
    address: 'AA:01',
    name: 'Comet',
    added: DateTime.utc(2025),
  );
  final bolt = GarageBike(
    address: 'AA:02',
    name: 'Bolt',
    added: DateTime.utc(2025, 2),
    model: VehicleModel.raider,
  );
  final garage = Garage(bikes: [comet, bolt], selectedAddress: 'AA:01');

  late _Watch watch;
  late _Select select;
  late _Rename rename;
  late _Remove remove;
  late _UpdateProfile updateProfile;
  late StreamController<Garage> garages;

  setUp(() {
    watch = _Watch();
    select = _Select();
    rename = _Rename();
    remove = _Remove();
    updateProfile = _UpdateProfile();
    garages = StreamController<Garage>.broadcast();
    when(
      () => updateProfile(
        address: any(named: 'address'),
        profile: any(named: 'profile'),
      ),
    ).thenAnswer((_) async => const Right(null));
    when(() => watch()).thenAnswer((_) => garages.stream);
    when(
      () => select(address: any(named: 'address')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => rename(
        address: any(named: 'address'),
        name: any(named: 'name'),
      ),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => remove(address: any(named: 'address')),
    ).thenAnswer((_) async => const Right(null));
  });

  tearDown(() => garages.close());

  GarageBloc build() => GarageBloc(
    watchGarage: watch,
    selectBike: select,
    renameBike: rename,
    removeBike: remove,
    updateBikeProfile: updateProfile,
  );

  blocTest<GarageBloc, GarageState>(
    'started follows the garage',
    build: build,
    act: (bloc) async {
      bloc.add(const GarageStarted());
      await pumpEventQueue();
      garages
        ..add(const Garage())
        ..add(garage);
    },
    expect: () => [
      const GarageState(loaded: true),
      GarageState(garage: garage, loaded: true),
    ],
  );

  blocTest<GarageBloc, GarageState>(
    'a broken garage stream reports the failure',
    build: build,
    act: (bloc) async {
      bloc.add(const GarageStarted());
      await pumpEventQueue();
      garages.addError(_failure);
    },
    expect: () => [const GarageState(loaded: true, failure: _failure)],
  );

  blocTest<GarageBloc, GarageState>(
    'an unexpected stream error reports an unknown failure',
    build: build,
    act: (bloc) async {
      bloc.add(const GarageStarted());
      await pumpEventQueue();
      garages.addError(StateError('boom'));
    },
    expect: () => [const GarageState(loaded: true, failure: Failure.unknown())],
  );

  blocTest<GarageBloc, GarageState>(
    'select, rename and remove call their use cases',
    build: build,
    act: (bloc) => bloc
      ..add(const GarageBikeSelected('AA:02'))
      ..add(const GarageBikeRenamed('AA:02', 'Zippy'))
      ..add(const GarageBikeRemoved('AA:01')),
    expect: () => const <GarageState>[],
    verify: (_) {
      verify(() => select(address: 'AA:02')).called(1);
      verify(() => rename(address: 'AA:02', name: 'Zippy')).called(1);
      verify(() => remove(address: 'AA:01')).called(1);
    },
  );

  blocTest<GarageBloc, GarageState>(
    'a failed mutation is reported and cleared by the next one',
    build: build,
    setUp: () => when(
      () => remove(address: any(named: 'address')),
    ).thenAnswer((_) async => const Left(_failure)),
    act: (bloc) => bloc
      ..add(const GarageBikeRemoved('AA:01'))
      ..add(const GarageBikeSelected('AA:02')),
    expect: () => [const GarageState(failure: _failure), const GarageState()],
  );

  group('saving vehicle details', () {
    const profile = VehicleProfile(tankLitres: 5.8, ratedKmpl: 42);

    blocTest<GarageBloc, GarageState>(
      'saves through the use case and reports saving then saved',
      build: build,
      act: (bloc) =>
          bloc.add(const GarageProfileSaveRequested('AA:01', profile)),
      expect: () => [
        const GarageState(profileSave: ProfileSaveStatus.saving),
        const GarageState(profileSave: ProfileSaveStatus.saved),
      ],
      verify: (_) => verify(
        () => updateProfile(address: 'AA:01', profile: profile),
      ).called(1),
    );

    blocTest<GarageBloc, GarageState>(
      'a failed save reports the failure without touching the garage failure',
      build: build,
      setUp: () => when(
        () => updateProfile(
          address: any(named: 'address'),
          profile: any(named: 'profile'),
        ),
      ).thenAnswer((_) async => const Left(_failure)),
      act: (bloc) =>
          bloc.add(const GarageProfileSaveRequested('AA:01', profile)),
      expect: () => [
        const GarageState(profileSave: ProfileSaveStatus.saving),
        const GarageState(
          profileSave: ProfileSaveStatus.failed,
          profileFailure: _failure,
        ),
      ],
    );

    blocTest<GarageBloc, GarageState>(
      'a retry after a failure clears the failure while saving',
      build: build,
      seed: () => const GarageState(
        profileSave: ProfileSaveStatus.failed,
        profileFailure: _failure,
      ),
      act: (bloc) =>
          bloc.add(const GarageProfileSaveRequested('AA:01', profile)),
      expect: () => [
        const GarageState(profileSave: ProfileSaveStatus.saving),
        const GarageState(profileSave: ProfileSaveStatus.saved),
      ],
    );

    blocTest<GarageBloc, GarageState>(
      'keeps the mileage and fuel anchor while the editor was open',
      build: build,
      seed: () => GarageState(
        garage: Garage(
          bikes: [
            comet.copyWith(
              profile: const VehicleProfile(
                learnedKmpl: 39.5,
                fuelAnchorOdometerTenths: 1200,
                fuelAnchorLitres: 3.5,
              ),
            ),
          ],
          selectedAddress: 'AA:01',
        ),
      ),
      act: (bloc) =>
          bloc.add(const GarageProfileSaveRequested('AA:01', profile)),
      verify: (_) => verify(
        () => updateProfile(
          address: 'AA:01',
          profile: profile.copyWith(
            learnedKmpl: 39.5,
            fuelAnchorOdometerTenths: 1200,
            fuelAnchorLitres: 3.5,
          ),
        ),
      ).called(1),
    );
  });

  group('state', () {
    final state = GarageState(garage: garage, loaded: true);

    test('marks the selected scooter', () {
      expect(state.isSelected(bike: comet), isTrue);
      expect(state.isSelected(bike: bolt), isFalse);
      expect(state.selectedAddress, 'AA:01');
      expect(state.bikes, [comet, bolt]);
    });

    test('shows the empty state only once loaded', () {
      expect(const GarageState().showsEmpty, isFalse);
      expect(const GarageState(loaded: true).showsEmpty, isTrue);
      expect(state.showsEmpty, isFalse);
    });

    test('builds ids and details for each scooter', () {
      expect(state.tileId(bike: comet), 'garage_bike_AA01');
      expect(state.detail(bike: comet), 'AA:01 · In use');
      expect(state.detail(bike: bolt), startsWith('AA:02 · '));
      expect(state.useHint(bike: bolt), 'Use Bolt');
    });

    test('exposes the failure text', () {
      expect(state.errorText, isNull);
      expect(
        state.copyWith(failure: const Failure.unknown()).errorText,
        isNotEmpty,
      );
    });

    test('flags scooters whose details are incomplete', () {
      expect(state.needsDetails(bike: comet), isTrue);
      expect(state.selectedNeedsDetails, isTrue);
      final complete = comet.copyWith(
        profile: const VehicleProfile(tankLitres: 5.8, ratedKmpl: 42),
      );
      final done = GarageState(
        garage: Garage(bikes: [complete], selectedAddress: 'AA:01'),
        loaded: true,
      );
      expect(done.needsDetails(bike: complete), isFalse);
      expect(done.selectedNeedsDetails, isFalse);
      expect(const GarageState().selectedNeedsDetails, isFalse);
      expect(state.selectedBike, comet);
    });

    test('electric scooters only need a full-charge range', () {
      final electric = bolt.copyWith(
        model: VehicleModel.iqubeU347,
        profile: const VehicleProfile(fullRangeKm: 75),
      );
      expect(state.needsDetails(bike: electric), isFalse);
      expect(
        state.needsDetails(
          bike: electric.copyWith(profile: const VehicleProfile()),
        ),
        isTrue,
      );
    });

    test('shows registration and a profile summary on the tile', () {
      final bike = comet.copyWith(
        profile: const VehicleProfile(
          registration: 'BA 1 PA 1234',
          tankLitres: 5.8,
          ratedKmpl: 42,
          lastServiceOdometerKm: 2000,
          serviceIntervalKm: 3000,
        ),
      );
      expect(state.detail(bike: bike), 'BA 1 PA 1234 · AA:01 · In use');
      expect(
        state.profileSummary(bike: bike),
        '5.8 L · 42 km/l · Service at 5,000 km',
      );
      expect(
        state.subtitle(bike: bike),
        'BA 1 PA 1234 · AA:01 · In use\n5.8 L · 42 km/l · Service at 5,000 km',
      );
      expect(state.subtitle(bike: comet), 'AA:01 · In use');
    });

    test('exposes the profile failure text', () {
      expect(state.profileErrorText, isNull);
      expect(
        state
            .copyWith(profileFailure: const Failure.unknown())
            .profileErrorText,
        isNotEmpty,
      );
    });
  });
}
