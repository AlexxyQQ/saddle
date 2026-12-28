import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/services/vehicle/domain/entities/nav_step.dart';
import '../../../ride_assist/domain/usecases/watch_navigation_use_case.dart';
import '../enums/dashboard_navigation_status.dart';
import 'dashboard_navigation_state.dart';

export 'dashboard_navigation_state.dart';

@injectable
class DashboardNavigationCubit extends Cubit<DashboardNavigationState> {
  DashboardNavigationCubit({required WatchNavigationUseCase watchNavigation})
    : _watchNavigation = watchNavigation,
      super(const DashboardNavigationState());

  final WatchNavigationUseCase _watchNavigation;
  StreamSubscription<NavStep?>? _subscription;
  int _generation = 0;

  Future<void> watch() async {
    final generation = ++_generation;
    final previous = _subscription;
    _subscription = null;
    await previous?.cancel();
    if (isClosed || generation != _generation) {
      return;
    }
    emit(
      state.copyWith(status: DashboardNavigationStatus.loading, failure: null),
    );
    _subscription = _watchNavigation().listen(
      (step) {
        if (isClosed || generation != _generation) {
          return;
        }
        emit(
          DashboardNavigationState(
            status: step == null
                ? DashboardNavigationStatus.idle
                : DashboardNavigationStatus.active,
            step: step,
          ),
        );
      },
      onError: (Object error) {
        if (isClosed || generation != _generation) {
          return;
        }
        emit(
          state.copyWith(
            status: DashboardNavigationStatus.failure,
            failure: error is Failure ? error : const Failure.unknown(),
          ),
        );
      },
    );
  }

  @override
  Future<void> close() async {
    _generation++;
    await _subscription?.cancel();
    _subscription = null;
    return super.close();
  }
}
