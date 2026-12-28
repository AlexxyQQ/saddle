---
type: subsystem
summary: Template services: network, session, secure store, logger, analytics queue, FCM and local notifications, error handling.
entry_points:
  - lib/core/error/guard.dart
  - lib/core/services/notification/data/notification_service.dart
  - lib/core/services/analytics/domain/analytics_service.dart
  - lib/core/services/logger/data/app_logger.dart
  - docs/adr/0002-session-and-storage.md
  - docs/adr/0003-network-and-failures.md
  - docs/adr/0005-telemetry-and-notifications.md
covers:
  - lib/core/error/**
  - lib/core/network/**
  - lib/core/session/**
  - lib/core/generic/**
  - lib/core/services/analytics/**
  - lib/core/services/logger/**
  - lib/core/services/notification/**
  - lib/core/services/navigation/**
  - lib/core/services/lifecycle/**
  - lib/core/services/firebase/**
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
---

- Template-derived and mostly dormant for a no-backend app: Dio client with refresh interceptors, session manager, FCM push token sync to ApiPaths.pushToken, analytics queue with local, API and optional Firebase destinations (collection disabled in manifest and plist). AppLogger redacts. Repositories return ResultFuture via guard(); data sources throw AppException. <!-- id:d3ac -->
- Services hardened from the template (uncommitted): logger redactor (16 KB cap, RedactedError to crash reporters), analytics (per-destination backoff, 4xx AnalyticsRejectedException drop, flush before identity switch, flush outside AsyncLock), push token sync (AsyncLock, generation guard, pendingUnregisterKey replay), tap router (primitive-only isolate payload, port 'saddle.notification_actions'), NavigationService buffers a failed path (hasPendingPath/openPendingPath, non-const ctor), FirebaseSetup.initialize caches the in-flight future. IPushMessagingClient gained onMessageOpenedApp and getInitialMessage; streams check FirebaseSetup.isReady lazily on listen. notification_channels uses dart:ui, not material. <!-- id:f6be -->
