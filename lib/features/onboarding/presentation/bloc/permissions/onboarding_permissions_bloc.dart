import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/failure.dart';
import '../../../../permission/domain/enums/app_permission.dart';
import '../../../../permission/domain/enums/app_permission_status.dart';
import '../../../../permission/domain/usecases/check_permission_use_case.dart';
import '../../../../permission/domain/usecases/open_permission_settings_use_case.dart';
import '../../../../permission/domain/usecases/request_permission_use_case.dart';
import 'cluster_permission_item.dart';
import 'onboarding_permissions_event.dart';
import 'onboarding_permissions_state.dart';

export 'cluster_permission_item.dart';
export 'onboarding_permissions_event.dart';
export 'onboarding_permissions_state.dart';

@injectable
class OnboardingPermissionsBloc
    extends Bloc<OnboardingPermissionsEvent, OnboardingPermissionsState> {
  OnboardingPermissionsBloc({
    required CheckPermissionUseCase check,
    required RequestPermissionUseCase request,
    required OpenPermissionSettingsUseCase openSettings,
    @ignoreParam bool? isAndroid,
  }) : _check = check,
       _request = request,
       _openSettings = openSettings,
       _isAndroid =
           isAndroid ??
           (!kIsWeb && defaultTargetPlatform == TargetPlatform.android),
       super(const OnboardingPermissionsState(isLoading: true)) {
    on<OnboardingPermissionsEvent>(_handle, transformer: sequential());
  }

  final CheckPermissionUseCase _check;
  final RequestPermissionUseCase _request;
  final OpenPermissionSettingsUseCase _openSettings;
  final bool _isAndroid;

  Future<void> _handle(
    OnboardingPermissionsEvent event,
    Emitter<OnboardingPermissionsState> emit,
  ) => switch (event) {
    OnboardingPermissionsStarted() ||
    OnboardingPermissionsRefreshed() => _refresh(emit),
    OnboardingPermissionsAllRequested() => _requestAll(emit),
    OnboardingPermissionRequested(:final permission) => _requestPending(
      emit,
      targets: [
        for (final item in state.items)
          if (item.isPending && item.permission == permission) item,
      ],
      all: false,
    ),
  };

  Future<void> _requestAll(Emitter<OnboardingPermissionsState> emit) async {
    if (state.hasRequestedAll) {
      return;
    }
    await _requestPending(
      emit,
      targets: [
        for (final item in state.items)
          if (item.isPending) item,
      ],
      all: true,
    );
  }

  Future<void> _requestPending(
    Emitter<OnboardingPermissionsState> emit, {
    required List<ClusterPermissionItem> targets,
    required bool all,
  }) async {
    if (targets.isEmpty && !all) {
      return;
    }
    emit(
      OnboardingPermissionsState(
        items: state.items,
        isRequesting: true,
        hasRequestedAll: state.hasRequestedAll,
      ),
    );
    var items = state.items;
    Failure? failure;
    AppPermission? changed;
    var needsSettings = false;
    final attempted = <AppPermission>{};
    for (final target in targets) {
      if (isClosed) {
        return;
      }
      if (!attempted.add(target.permission.requestGroup)) {
        continue;
      }
      if (target.status.requiresSettings) {
        needsSettings = true;
        continue;
      }
      final result = await _request(permission: target.permission);
      result.fold((error) => failure ??= error, (status) {
        changed = target.permission;
        items = List.unmodifiable([
          for (final item in items)
            if (item.isAvailable &&
                item.permission.requestGroup == target.permission.requestGroup)
              ClusterPermissionItem(
                permission: item.permission,
                status: status,
                isAvailable: true,
              )
            else
              item,
        ]);
      });
    }
    if (needsSettings && !isClosed) {
      final result = await _openSettings();
      result.fold((error) => failure ??= error, (opened) {
        if (!opened) {
          failure ??= const Failure.unknown();
        }
      });
    }
    emit(
      OnboardingPermissionsState(
        items: items,
        lastChanged: changed,
        hasRequestedAll: state.hasRequestedAll || all,
        failure: failure,
      ),
    );
  }

  Future<void> _refresh(Emitter<OnboardingPermissionsState> emit) async {
    emit(
      OnboardingPermissionsState(
        items: state.items,
        isLoading: true,
        hasRequestedAll: state.hasRequestedAll,
        lastChanged: state.lastChanged,
      ),
    );
    final available = OnboardingPermissionsState.clusterOrder
        .where((p) => p.isAvailable(isAndroid: _isAndroid))
        .toList();
    final statuses = <AppPermission, AppPermissionStatus>{};
    Failure? failure;
    for (final group in available.map((p) => p.requestGroup).toSet()) {
      if (isClosed) {
        return;
      }
      final result = await _check(permission: group);
      result.fold(
        (error) => failure ??= error,
        (status) => statuses[group] = status,
      );
    }
    final previous = {
      for (final item in state.items) item.permission: item.status,
    };
    final isIncomplete = available.any(
      (p) => !statuses.containsKey(p.requestGroup) && !previous.containsKey(p),
    );
    if (isIncomplete) {
      emit(
        OnboardingPermissionsState(
          hasRequestedAll: state.hasRequestedAll,
          failure: failure,
        ),
      );
      return;
    }
    emit(
      OnboardingPermissionsState(
        items: List.unmodifiable([
          for (final p in OnboardingPermissionsState.clusterOrder)
            if (p.isAvailable(isAndroid: _isAndroid))
              ClusterPermissionItem(
                permission: p,
                isAvailable: true,
                status: statuses[p.requestGroup] ?? previous[p]!,
              )
            else
              ClusterPermissionItem.unknown(permission: p),
        ]),
        hasRequestedAll: state.hasRequestedAll,
        lastChanged: state.lastChanged,
        failure: failure,
      ),
    );
  }
}
