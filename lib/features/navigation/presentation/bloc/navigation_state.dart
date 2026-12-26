import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/entities/guidance_snapshot.dart';
import '../../domain/entities/nav_route.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/places_book.dart';
import '../enums/navigation_stage.dart';

part 'navigation_state.freezed.dart';

@freezed
abstract class NavigationState with _$NavigationState {
  const NavigationState._();

  const factory NavigationState({
    @Default(NavigationStage.search) NavigationStage stage,
    @Default(false) bool loaded,
    @Default(PlacesBook()) PlacesBook book,
    @Default('') String query,
    @Default(<Place>[]) List<Place> results,
    @Default(false) bool searching,
    Failure? searchFailure,
    Place? picked,
    GeoPoint? here,
    Place? destination,
    NavRoute? route,
    @Default(false) bool routing,
    Failure? routeFailure,
    @Default(false) bool noGps,
    @Default(GuidanceSnapshot()) GuidanceSnapshot guidance,
  }) = _NavigationState;

  static const int minQueryLength = 3;

  bool get canSearch => loaded && book.disclosed;

  bool get hasQuery => query.trim().length >= minQueryLength;

  bool get previewReady => route != null && !routing;

  GeoPoint? get mapCenter =>
      here ??
      book.recents.firstOrNull?.point ??
      book.home?.point ??
      book.work?.point;
}
