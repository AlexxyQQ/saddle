import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../domain/entities/vehicle_search_notice.dart';
import '../../domain/entities/vehicle_search_status.dart';
import '../../domain/usecases/publish_vehicle_search_notice_use_case.dart';
import '../../domain/usecases/watch_vehicle_search_status_use_case.dart';

@lazySingleton
class VehicleSearchNotifier with WidgetsBindingObserver {
  VehicleSearchNotifier({
    required WatchVehicleSearchStatusUseCase watchStatus,
    required PublishVehicleSearchNoticeUseCase publish,
  }) : _watchStatus = watchStatus,
       _publish = publish;

  final WatchVehicleSearchStatusUseCase _watchStatus;
  final PublishVehicleSearchNoticeUseCase _publish;
  StreamSubscription<VehicleSearchStatus>? _statuses;
  VehicleSearchStatus? _last;

  void start() {
    if (_statuses != null) {
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    _statuses = _watchStatus().distinct().listen((status) {
      _last = status;
      unawaited(_show(status: status));
    });
  }

  @disposeMethod
  Future<void> stop() async {
    WidgetsBinding.instance.removeObserver(this);
    final statuses = _statuses?.cancel();
    _statuses = null;
    await statuses;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final last = _last;
    if (state == AppLifecycleState.resumed && last != null) {
      unawaited(_show(status: last));
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    final last = _last;
    if (last != null) {
      unawaited(_show(status: last));
    }
  }

  Future<void> _show({required VehicleSearchStatus status}) async {
    final name = status.vehicleName;
    final result = await _publish(
      notice: VehicleSearchNotice(
        status: status,
        searchingTitle: LocaleKeys.features_vehicleSearch_notice_searching.tr(
          args: [name],
        ),
        connectedTitle: LocaleKeys.features_vehicleSearch_notice_connected.tr(
          args: [name],
        ),
        hint: LocaleKeys.features_vehicleSearch_notice_hint.tr(),
        stopLabel: LocaleKeys.features_vehicleSearch_notice_stop.tr(),
      ),
    );
    result.match(
      (failure) => AppLogger.warning(
        'Vehicle search status not published',
        error: failure,
        name: 'VehicleSearch',
      ),
      (started) {
        if (!started && status.phase.runsService) {
          AppLogger.debug(
            'Vehicle search service not started',
            name: 'VehicleSearch',
          );
        }
      },
    );
  }
}
