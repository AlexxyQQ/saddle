import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../services/map/domain/entities/map_tile_source.dart';

part 'ride_basemap_state.freezed.dart';

@freezed
abstract class RideBasemapState with _$RideBasemapState {
  const factory RideBasemapState({
    MapTileSource? source,
    @Default(false) bool backup,
    @Default(0) int revision,
  }) = _RideBasemapState;
}
