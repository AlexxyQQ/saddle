import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/features/vehicle_search/data/services/link_vehicle_search_keeper.dart';
import 'package:saddle/features/vehicle_search/domain/enums/vehicle_search_phase.dart';
import 'package:saddle/features/vehicle_search/domain/usecases/set_vehicle_search_enabled_use_case.dart';
import 'package:saddle/features/vehicle_search/domain/usecases/watch_vehicle_search_enabled_use_case.dart';
import 'package:saddle/features/vehicle_search/domain/usecases/watch_vehicle_search_status_use_case.dart';
import 'package:saddle/features/vehicle_search/presentation/bloc/vehicle_search_cubit.dart';

import '../helpers.dart';

void main() {
  late SearchRepository repository;
  late SearchLink link;
  late LinkVehicleSearchKeeper keeper;

  setUp(() {
    repository = SearchRepository();
    link = SearchLink();
    keeper = LinkVehicleSearchKeeper(
      link: link,
      garage: SearchGarage(addresses: ['AA'], selected: 'AA'),
      repository: repository,
    );
  });

  tearDown(() => keeper.stop());

  VehicleSearchCubit build() => VehicleSearchCubit(
    watchEnabled: WatchVehicleSearchEnabledUseCase(repository: repository),
    watchStatus: WatchVehicleSearchStatusUseCase(keeper: keeper),
    setEnabled: SetVehicleSearchEnabledUseCase(repository: repository),
  );

  blocTest<VehicleSearchCubit, VehicleSearchState>(
    'shows the setting and the live search status',
    build: build,
    act: (cubit) async {
      cubit.start();
      keeper.start();
      await Future<void>.delayed(Duration.zero);
      link.setStatus(VehicleLinkStatus.connected);
    },
    verify: (cubit) {
      expect(cubit.state.enabled, isTrue);
      expect(cubit.state.status.phase, VehicleSearchPhase.connected);
      expect(cubit.state.status.vehicleName, 'Bike AA');
    },
  );

  blocTest<VehicleSearchCubit, VehicleSearchState>(
    'turning search off saves it and stops the keeper searching',
    build: build,
    act: (cubit) async {
      cubit.start();
      keeper.start();
      await Future<void>.delayed(Duration.zero);
      await cubit.toggle(enabled: false);
      await Future<void>.delayed(Duration.zero);
    },
    verify: (cubit) {
      expect(repository.enabled, isFalse);
      expect(cubit.state.enabled, isFalse);
      expect(cubit.state.saving, isFalse);
      expect(keeper.current.persistent, isFalse);
    },
  );

  blocTest<VehicleSearchCubit, VehicleSearchState>(
    'reverts the switch when the setting cannot be saved',
    setUp: () => repository.saveFailure = const Failure.unknown(),
    build: build,
    act: (cubit) => cubit.toggle(enabled: false),
    expect: () => [
      const VehicleSearchState(enabled: false, saving: true),
      const VehicleSearchState(failure: Failure.unknown()),
    ],
  );
}
