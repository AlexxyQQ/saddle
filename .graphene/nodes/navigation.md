---
type: subsystem
summary: In-app turn-by-turn on Android and iOS: Photon search, Valhalla routing, progress, off-route reroute, arrival; turns go to the cluster through the ride-assist navigation session.
entry_points:
  - lib/features/navigation/data/services/location_navigation_guidance.dart
  - lib/features/navigation/domain/helpers/route_tracker.dart
  - lib/features/navigation/presentation/bloc/navigation_bloc.dart
  - lib/features/navigation/data/helpers/valhalla_maneuvers.dart
  - lib/app/composition/navigation_slot.dart
covers:
  - lib/features/navigation/**
  - lib/app/composition/navigation_card.dart
  - lib/app/composition/navigation_slot.dart
  - lib/core/services/map/**
  - lib/core/presentation/map/**
  - docs/adr/0017-in-app-navigation.md
edges:
  - to: ride-assist type: depends_on reason: Sends NavStep through INavigationSession.guide/endGuidance; in-app guidance suppresses Google Maps notices while on.
  - to: analytics-rides type: depends_on reason: Reuses IRidePlaceDataSource (fixes, signals, currentFix) and the map widgets that moved to core/presentation/map.
  - to: dashboard type: related_to reason: Entry card is the dashboard 'navigation' slot, composed in app/composition.
---

- Services and policy (ADR 0017): Valhalla at valhalla1.openstreetmap.de (costing motor_scooter) and Photon at photon.komoot.io, base URLs in ApiConstants, own Dio clients in NavigationHttp with User-Agent 'Saddle' and X-Client-Id 'saddle'. FOSSGIS terms allow max 1 routing request per second, so RequestPacer gates each service by 1 s. Photon search sends no bias position and only sends lang for en/de/fr/it. Search is disabled until the first-use disclosure is accepted (PlacesBook.disclosed). The Valhalla maintainers should be told about the app (their README asks). <!-- id:1c1e -->
- Guidance flow: LocationNavigationGuidance (data/services) watches IRidePlaceDataSource fixes via RideNavigationLocation, runs RouteTracker (windowed nearest-segment search, wide search past 150 m), OffRouteWatch (lateral minus accuracy above 50 m for 3 fixes and 5 s) and RerouteThrottle (15 s, doubling to 60 s on failure; failed() recomputes next-allowed time). Arrival = remaining at most clamp(accuracy, 25, 60) m. It publishes NavStep via INavigationSession.guide and endGuidance. The route lives in memory only. Roundabout (Valhalla type 26) is mapped by entry vs exit bearing, not by traffic side, since Nepal drives left. <!-- id:8d5e -->
- Gotchas: bloc_concurrency restartable() does not stop a handler's own await, so a Future.delayed debounce inside the handler still sent every request; the query event uses rxdart debounceTime + switchMap as its transformer instead (a bloc test covers it). Freezed demands fromJson when a freezed class has a factory named fromJson-like; ValhallaRouteModel uses fromResponse for that reason. Under fakeAsync, awaiting StreamSubscription.cancel hangs, so _release() uses unawaited. Not hardware tested: two concurrent location streams (ride recorder plus navigation) with the Android foreground notification text, iOS background location with the screen locked, cluster rendering of Valhalla instruction text. <!-- id:090b -->
