import 'package:equatable/equatable.dart';

import '../../domain/entities/geo_point.dart';
import '../../domain/entities/place.dart';
import '../../domain/enums/saved_place_kind.dart';

sealed class NavigationEvent extends Equatable {
  const NavigationEvent();

  @override
  List<Object?> get props => const [];
}

final class NavigationStarted extends NavigationEvent {
  const NavigationStarted();
}

final class NavigationQueryChanged extends NavigationEvent {
  const NavigationQueryChanged({
    required this.query,
    required this.languageCode,
  });

  final String query;
  final String languageCode;

  @override
  List<Object?> get props => [query, languageCode];
}

final class NavigationPlaceChosen extends NavigationEvent {
  const NavigationPlaceChosen(this.place);

  final Place place;

  @override
  List<Object?> get props => [place];
}

final class NavigationPinRequested extends NavigationEvent {
  const NavigationPinRequested();
}

final class NavigationPinDropped extends NavigationEvent {
  const NavigationPinDropped(this.point);

  final GeoPoint point;

  @override
  List<Object?> get props => [point];
}

final class NavigationSearchRequested extends NavigationEvent {
  const NavigationSearchRequested();
}

final class NavigationDisclosureAccepted extends NavigationEvent {
  const NavigationDisclosureAccepted();
}

final class NavigationRouteRetried extends NavigationEvent {
  const NavigationRouteRetried();
}

final class NavigationGuidanceStarted extends NavigationEvent {
  const NavigationGuidanceStarted();
}

final class NavigationGuidanceStopped extends NavigationEvent {
  const NavigationGuidanceStopped();
}

final class NavigationPlaceForgotten extends NavigationEvent {
  const NavigationPlaceForgotten(this.place);

  final Place place;

  @override
  List<Object?> get props => [place];
}

final class NavigationSavedChanged extends NavigationEvent {
  const NavigationSavedChanged({required this.kind, this.place});

  final SavedPlaceKind kind;
  final Place? place;

  @override
  List<Object?> get props => [kind, place];
}
