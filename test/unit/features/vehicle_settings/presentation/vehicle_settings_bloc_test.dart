import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/vehicle_display_info.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/vehicle_settings.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/get_vehicle_settings_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/save_vehicle_settings_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/send_vehicle_settings_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/watch_vehicle_display_info_use_case.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/vehicle_settings_bloc.dart';
import 'package:saddle/features/vehicle_settings/presentation/enums/vehicle_settings_status.dart';

import '../../../../widget/helpers/test_app.dart';

class _Get extends Mock implements GetVehicleSettingsUseCase {}

class _Save extends Mock implements SaveVehicleSettingsUseCase {}

class _Send extends Mock implements SendVehicleSettingsUseCase {}

class _Watch extends Mock implements WatchVehicleDisplayInfoUseCase {}

const _failure = Failure(messageKey: 'error.key', type: FailureType.network);

void main() {
  setUpAll(loadTestTranslations);
  const settings = VehicleSettings(vehicleName: 'LCD');
  const info = VehicleDisplayInfo(model: VehicleModel.raider, connected: true);
  late _Get get;
  late _Save save;
  late _Send send;
  late _Watch watch;
  late StreamController<VehicleDisplayInfo> infos;
  setUpAll(() => registerFallbackValue(settings));
  setUp(() {
    get = _Get();
    save = _Save();
    send = _Send();
    watch = _Watch();
    infos = StreamController.broadcast();
    when(() => get()).thenAnswer((_) async => const Right(settings));
    when(() => watch()).thenAnswer((_) => infos.stream);
    when(
      () => save(settings: any(named: 'settings')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => send(settings: any(named: 'settings')),
    ).thenAnswer((_) async => const Right(null));
  });
  tearDown(() => infos.close());

  VehicleSettingsBloc build() => VehicleSettingsBloc(
    getVehicleSettings: get,
    saveVehicleSettings: save,
    sendVehicleSettings: send,
    watchVehicleDisplayInfo: watch,
  );

  const ready = VehicleSettingsState(
    status: VehicleSettingsStatus.ready,
    settings: settings,
  );

  blocTest<VehicleSettingsBloc, VehicleSettingsState>(
    'loads the settings and follows the display',
    build: build,
    act: (bloc) async {
      bloc.add(const VehicleSettingsStarted());
      await pumpEventQueue();
      infos.add(info);
    },
    expect: () => [
      const VehicleSettingsState(),
      ready,
      ready.copyWith(info: info),
    ],
  );

  blocTest<VehicleSettingsBloc, VehicleSettingsState>(
    'nothing paired is empty and errors are shown',
    build: build,
    setUp: () => when(() => get()).thenAnswer((_) async => const Right(null)),
    act: (bloc) async {
      bloc.add(const VehicleSettingsStarted());
      await pumpEventQueue();
      when(() => get()).thenAnswer((_) async => const Left(_failure));
      bloc.add(const VehicleSettingsStarted());
    },
    expect: () => const [
      VehicleSettingsState(),
      VehicleSettingsState(status: VehicleSettingsStatus.empty),
      VehicleSettingsState(),
      VehicleSettingsState(
        status: VehicleSettingsStatus.failure,
        failure: _failure,
      ),
    ],
  );

  blocTest<VehicleSettingsBloc, VehicleSettingsState>(
    'every edit is saved',
    build: build,
    seed: () => ready,
    act: (bloc) => bloc
      ..add(const VehicleSettingsModelPicked(VehicleModel.raider))
      ..add(const VehicleSettingsRiderNameChanged('Ayaan'))
      ..add(const VehicleSettingsLineOneChanged('One'))
      ..add(const VehicleSettingsLineTwoChanged('Two'))
      ..add(const VehicleSettingsOverspeedToggled(true))
      ..add(const VehicleSettingsOverspeedChanged(80))
      ..add(const VehicleSettingsOverspeedToggled(false))
      ..add(const VehicleSettingsModelPicked(null)),
    expect: () => [
      for (final s in const [
        VehicleSettings(vehicleName: 'LCD', model: VehicleModel.raider),
        VehicleSettings(
          vehicleName: 'LCD',
          model: VehicleModel.raider,
          riderName: 'Ayaan',
        ),
        VehicleSettings(
          vehicleName: 'LCD',
          model: VehicleModel.raider,
          riderName: 'Ayaan',
          lineOne: 'One',
        ),
        VehicleSettings(
          vehicleName: 'LCD',
          model: VehicleModel.raider,
          riderName: 'Ayaan',
          lineOne: 'One',
          lineTwo: 'Two',
        ),
        VehicleSettings(
          vehicleName: 'LCD',
          model: VehicleModel.raider,
          riderName: 'Ayaan',
          lineOne: 'One',
          lineTwo: 'Two',
          overspeedKmh: 60,
        ),
        VehicleSettings(
          vehicleName: 'LCD',
          model: VehicleModel.raider,
          riderName: 'Ayaan',
          lineOne: 'One',
          lineTwo: 'Two',
          overspeedKmh: 80,
        ),
        VehicleSettings(
          vehicleName: 'LCD',
          model: VehicleModel.raider,
          riderName: 'Ayaan',
          lineOne: 'One',
          lineTwo: 'Two',
        ),
        VehicleSettings(
          vehicleName: 'LCD',
          riderName: 'Ayaan',
          lineOne: 'One',
          lineTwo: 'Two',
        ),
      ])
        ready.copyWith(settings: s),
    ],
    verify: (_) =>
        verify(() => save(settings: any(named: 'settings'))).called(8),
  );

  blocTest<VehicleSettingsBloc, VehicleSettingsState>(
    'weather and place toggles are saved',
    build: build,
    seed: () => ready,
    act: (bloc) => bloc
      ..add(const VehicleSettingsWeatherToggled(false))
      ..add(const VehicleSettingsPlaceToggled(false))
      ..add(const VehicleSettingsWeatherToggled(true)),
    expect: () => [
      ready.copyWith(settings: settings.copyWith(showWeather: false)),
      ready.copyWith(
        settings: settings.copyWith(showWeather: false, showPlace: false),
      ),
      ready.copyWith(settings: settings.copyWith(showPlace: false)),
    ],
    verify: (_) =>
        verify(() => save(settings: any(named: 'settings'))).called(3),
  );

  test('weather hints follow what the resolved display can show', () {
    expect(ready.copyWith(info: info).weatherHint, isNull);
    const lcd = VehicleDisplayInfo(model: VehicleModel.iqubeU347);
    expect(ready.copyWith(info: lcd).weatherHint, isNotNull);
    expect(ready.copyWith(info: lcd).placeHint, isNotNull);
    expect(ready.showWeather, isTrue);
    expect(ready.showPlace, isTrue);
  });

  blocTest<VehicleSettingsBloc, VehicleSettingsState>(
    'Auto keeps a detected model',
    build: build,
    seed: () => ready.copyWith(
      settings: settings.copyWith(
        model: VehicleModel.ntorqSmartXonnect,
        detected: true,
      ),
    ),
    act: (bloc) => bloc.add(const VehicleSettingsModelPicked(null)),
    expect: () => <VehicleSettingsState>[],
  );

  blocTest<VehicleSettingsBloc, VehicleSettingsState>(
    'a failed save is reported',
    build: build,
    setUp: () => when(
      () => save(settings: any(named: 'settings')),
    ).thenAnswer((_) async => const Left(_failure)),
    seed: () => ready,
    act: (bloc) => bloc.add(const VehicleSettingsRiderNameChanged('A')),
    expect: () => [
      ready.copyWith(settings: settings.copyWith(riderName: 'A')),
      ready.copyWith(
        settings: settings.copyWith(riderName: 'A'),
        failure: _failure,
      ),
    ],
  );

  blocTest<VehicleSettingsBloc, VehicleSettingsState>(
    'send to display reports progress and the result',
    build: build,
    seed: () => ready.copyWith(info: info),
    act: (bloc) async {
      bloc.add(const VehicleSettingsSendRequested());
      await pumpEventQueue();
      when(
        () => send(settings: any(named: 'settings')),
      ).thenAnswer((_) async => const Left(_failure));
      bloc.add(const VehicleSettingsSendRequested());
    },
    expect: () => [
      ready.copyWith(info: info, sending: true),
      ready.copyWith(info: info, sent: true),
      ready.copyWith(info: info, sending: true),
      ready.copyWith(info: info, failure: _failure),
    ],
  );

  test('state text and send rules', () {
    expect(ready.canSend, isFalse);
    expect(ready.copyWith(info: info).canSend, isTrue);
    expect(ready.copyWith(info: info, sending: true).canSend, isFalse);
    expect(ready.resolvedModel, VehicleModel.fallback);
    expect(ready.overspeedKmh, VehicleSettings.defaultOverspeedKmh);
    expect(ready.overspeedDivisions, 18);
  });

  blocTest<VehicleSettingsBloc, VehicleSettingsState>(
    'ride assist toggles and the reject message are saved',
    build: build,
    seed: () => ready,
    act: (bloc) => bloc
      ..add(const VehicleSettingsTurnsToggled(false))
      ..add(const VehicleSettingsCallerToggled(false))
      ..add(const VehicleSettingsCallButtonsToggled(false))
      ..add(const VehicleSettingsRejectSmsToggled(true))
      ..add(const VehicleSettingsRejectMessageChanged('Riding')),
    expect: () => [
      ready.copyWith(settings: settings.copyWith(showTurns: false)),
      ready.copyWith(
        settings: settings.copyWith(showTurns: false, showCaller: false),
      ),
      ready.copyWith(
        settings: settings.copyWith(
          showTurns: false,
          showCaller: false,
          callButtons: false,
        ),
      ),
      ready.copyWith(
        settings: settings.copyWith(
          showTurns: false,
          showCaller: false,
          callButtons: false,
          rejectSms: true,
        ),
      ),
      ready.copyWith(
        settings: settings.copyWith(
          showTurns: false,
          showCaller: false,
          callButtons: false,
          rejectSms: true,
          rejectSmsText: 'Riding',
        ),
      ),
    ],
    verify: (_) =>
        verify(() => save(settings: any(named: 'settings'))).called(5),
  );

  test('ride assist state', () {
    expect(ready.showTurns, isTrue);
    expect(ready.showCaller, isTrue);
    expect(ready.callButtons, isTrue);
    expect(ready.rejectSms, isFalse);
    expect(ready.canEditRejectMessage, isFalse);
    final sms = ready.copyWith(
      settings: settings.copyWith(rejectSms: true, rejectSmsText: 'Hi'),
    );
    expect(sms.canEditRejectMessage, isTrue);
    expect(sms.rejectMessage, 'Hi');
    expect(sms.rejectMessageMax, 160);
    expect(sms.rejectMessageHint, isNotEmpty);
    expect(
      sms
          .copyWith(settings: sms.settings!.copyWith(callButtons: false))
          .canEditRejectMessage,
      isFalse,
    );
    expect(const VehicleSettingsState().showTurns, isTrue);
  });

  blocTest<VehicleSettingsBloc, VehicleSettingsState>(
    'native music and message counts toggles are saved',
    build: build,
    seed: () => ready,
    act: (bloc) => bloc
      ..add(const VehicleSettingsNativeMusicToggled(true))
      ..add(const VehicleSettingsMessageCountsToggled(true)),
    expect: () => [
      ready.copyWith(settings: settings.copyWith(nativeMusic: true)),
      ready.copyWith(
        settings: settings.copyWith(nativeMusic: true, messageCounts: true),
      ),
    ],
    verify: (_) =>
        verify(() => save(settings: any(named: 'settings'))).called(2),
  );

  test('native music support follows the resolved model', () {
    expect(ready.nativeMusic, isFalse);
    expect(ready.messageCounts, isFalse);
    expect(ready.nativeMusicSupported, isFalse);
    expect(
      ready
          .copyWith(
            info: const VehicleDisplayInfo(model: VehicleModel.jupiterU279),
          )
          .nativeMusicSupported,
      isTrue,
    );
  });
}
