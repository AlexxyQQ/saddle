import '../domain/analytics_destination.dart';

final class AnalyticsDestinationRegistry {
  AnalyticsDestinationRegistry({
    required List<IAnalyticsDestination> destinations,
  }) : destinations = List.unmodifiable(destinations);

  final List<IAnalyticsDestination> destinations;

  Set<String> get ids => {for (final d in destinations) d.id};
}
