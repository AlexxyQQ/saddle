import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/enums/caller_sharing_status.dart';
import '../../domain/usecases/set_caller_sharing_use_case.dart';
import '../../domain/usecases/watch_caller_sharing_use_case.dart';
import 'caller_sharing_state.dart';

export 'caller_sharing_state.dart';

@injectable
class CallerSharingCubit extends Cubit<CallerSharingState> {
  CallerSharingCubit({
    required WatchCallerSharingUseCase watchCallerSharing,
    required SetCallerSharingUseCase setCallerSharing,
  }) : _watchCallerSharing = watchCallerSharing,
       _setCallerSharing = setCallerSharing,
       super(const CallerSharingState());

  final WatchCallerSharingUseCase _watchCallerSharing;
  final SetCallerSharingUseCase _setCallerSharing;
  StreamSubscription<CallerSharingStatus>? _changes;

  void start() {
    _changes ??= _watchCallerSharing().listen((status) {
      if (!isClosed) {
        emit(state.copyWith(status: status));
      }
    });
  }

  Future<void> toggle() async {
    if (state.saving) {
      return;
    }
    emit(state.copyWith(saving: true, failure: null));
    final result = await _setCallerSharing(enabled: !state.enabled);
    if (isClosed) {
      return;
    }
    emit(state.copyWith(saving: false, failure: result.getLeft().toNullable()));
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }
}
