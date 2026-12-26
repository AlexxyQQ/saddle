import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../services/map/domain/usecases/get_map_tile_source_use_case.dart';
import 'ride_basemap_state.dart';

export 'ride_basemap_state.dart';

@injectable
class RideBasemapCubit extends Cubit<RideBasemapState> {
  RideBasemapCubit({required GetMapTileSourceUseCase getMapTileSource})
    : _getMapTileSource = getMapTileSource,
      super(const RideBasemapState());

  static const Duration retryStep = Duration(seconds: 20);
  static const int maxRetrySteps = 6;

  final GetMapTileSourceUseCase _getMapTileSource;
  Timer? _retry;
  int _retries = 0;

  Future<void> load() async {
    final result = await _getMapTileSource();
    if (isClosed) {
      return;
    }
    final source = result.fold((_) => null, (source) => source);
    if (source != null && source.live) {
      emit(
        state.copyWith(
          source: source,
          revision: state.backup ? state.revision + 1 : state.revision,
        ),
      );
      return;
    }
    emit(state.copyWith(source: state.source ?? source));
    tilesFailed();
  }

  void tilesFailed() {
    if (isClosed) {
      return;
    }
    emit(state.copyWith(backup: true));
    if (_retry?.isActive ?? false) {
      return;
    }
    if (_retries < maxRetrySteps) {
      _retries++;
    }
    _retry = Timer(retryStep * _retries, () => unawaited(load()));
  }

  @override
  Future<void> close() {
    _retry?.cancel();
    return super.close();
  }
}
