---
type: subsystem
summary: First-run flow (launch, permissions cockpit, pairing radar) and the single AppPermission enum, bloc, screen and guard.
entry_points:
  - lib/features/permission/domain/enums/app_permission.dart
  - lib/features/permission/data/helpers/platform_permissions.dart
  - lib/features/permission/presentation/enums/permission_content.dart
  - lib/features/onboarding/presentation/routes/onboarding_routes.dart
  - lib/features/onboarding/data/data_sources/remote/reactive_ble_vehicle_data_source.dart
  - lib/features/permission/README.md
covers:
  - lib/features/onboarding/**
  - lib/features/permission/**
  - lib/features/splash/**
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: vehicle-link type: related_to reason: Pairing screen scans and connects to the cluster
---

- AppPermission has 9 values; phone, sms, callLog, background and notificationListener are Android only. callLog is requested with the phone group; contacts are requested with phone. iOS location can ask for Always so ride tracking starts after a background reconnect. A skipped permission is a product choice and does not grant access. Adding one: enum, platform_permissions.dart, permission_content.dart, 4 translation keys. <!-- id:8b2e -->
- PermissionBloc serialises per-permission OS check/request with AsyncLock. PermissionScreen._finish pops if router.canPop() else replaceAll([SplashRoute]) so a deep-linked /permission/:p never bypasses onboarding. SplashScreen awaits router.replaceAll and only calls INotificationLaunch.openPendingLaunchDestination when onboarded. Widget tests landing on onboarding must not pumpAndSettle (infinite animations). <!-- id:2ab2 -->
