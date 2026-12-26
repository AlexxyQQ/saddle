import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/guidance_snapshot.dart';
import '../../domain/usecases/stop_guidance_use_case.dart';
import '../../domain/usecases/watch_guidance_use_case.dart';
import 'navigation_card_state.dart';

export 'navigation_card_state.dart';

@injectable
class NavigationCardCubit extends Cubit<NavigationCardState> {
  NavigationCardCubit({
    required WatchGuidanceUseCase watchGuidance,
    required StopGuidanceUseCase stopGuidance,
  }) : _watchGuidance = watchGuidance,
       _stopGuidance = stopGuidance,
       super(const NavigationCardState());

  final WatchGuidanceUseCase _watchGuidance;
  final StopGuidanceUseCase _stopGuidance;
  StreamSubscription<GuidanceSnapshot>? _subscription;

  void watch() {
    unawaited(_subscription?.cancel());
    _subscription = _watchGuidance().listen((guidance) {
      if (!isClosed) {
        emit(NavigationCardState(guidance: guidance));
      }
    });
  }

  Future<void> stop() => _stopGuidance();

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
