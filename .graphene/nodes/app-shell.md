---
type: subsystem
summary: Composition root: bootstrap order, get_it DI, router, global providers, slot compositions, locale cubit and translations.
entry_points:
  - lib/app/bootstrap.dart
  - lib/app/router/app_router.dart
  - lib/app/di/service_locator.dart
  - lib/app/composition/
  - lib/features/app_settings/presentation/bloc/locale_cubit.dart
  - assets/translations/en-GB.json
covers:
  - lib/app/**
  - lib/config/**
  - lib/main.dart
  - lib/features/app_settings/**
  - assets/translations/**
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: core-infrastructure type: depends_on reason: Bootstrap wires DI, session, analytics, notifications
  - to: design-system type: related_to reason: app_theme delegates to saddle_theme_data
  - to: build-tooling type: related_to reason: rps gen produces DI, routes, freezed, drift and LocaleKeys
---

- Bootstrap order (bootstrap.dart:40-131): env validate, localization init, DI, session restore, analytics, notifications, garage load, then start weather sync, ride assist, display-code sync, care monitor, Drive and local auto backup, ride recorder, missed-ride detector, care and search notifiers, vehicle search. New background services are started here (lines 98-110). <!-- id:a0f5 -->
- Two locales ship, en-GB (730 keys) and ne-NP (666 keys, 69 missing), but LocaleCubit.changeLocale has no caller in the UI so users cannot switch language. Keys are added to every JSON and regenerated with rps gen:keys into LocaleKeys. Blocs never call .tr(); state and enum getters translate on read. <!-- id:36d3 -->
- Bootstrap wraps startup in try/catch -> errors.onZoneError(fatal: true) + StartupErrorApp (lib/app/error/startup_error_app.dart). Analytics init/clearIdentity (3s), NotificationService (5s), IGarageStore.load (5s) are bounded via Bootstrap._bounded; every background start() goes through Bootstrap._start(name, () => locator<X>()...) so one failing service cannot block Crash Alert/Vehicle Search or runApp. Order is unchanged. onZoneError defaults fatal:false. <!-- id:75ed -->
