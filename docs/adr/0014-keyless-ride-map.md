# 0014. Draw ride maps without an API key, with a backup that always shows

Without a Geoapify key, ride maps used CARTO's public tiles. CARTO started to
answer those requests with a picture that reads "API KEY REQUIRED" and status
200, so no error handling could notice and every map showed that picture.

## Decision

**OpenFreeMap vector tiles are the main map.** They need no key or account. The
OpenMapTiles styles Positron (light theme) and Dark Matter (dark theme) are
bundled with their sprites under `assets/map/`, so only tiles come from the
network and both themes share them. CARTO, Geoapify and `GEOAPIFY_API_KEY` are
gone. Mapbox is not used; the `mapbox:` keys in the style files are metadata.

**The tile address is looked up each time a map opens.** OpenFreeMap's TileJSON
names the current build, whose path changes about weekly. If the lookup fails, a
bundled address is used so that tiles cached on the phone still show.

**The backup is drawn under the main map, not instead of it.** As soon as the
lookup, the style, the tile cache folder or any tile fails, `RideBasemapCubit` adds OpenStreetMap raster
tiles below the vector layer, color inverted in the dark theme. Vector tiles that
do load cover it. A missing tile counts as a failure, because OpenFreeMap answers
empty areas with a real tile. A tile that takes longer than 12 seconds fails too.

**The route never depends on tiles.** With no network at all, the route, stops
and replay stay on the style's own background color.

**It recovers without reopening the ride.** After a failure the map is loaded
again after 20 seconds, and up to 2 minutes apart if it keeps failing.

**`vector_tile` is overridden to version 4.** `vector_tile_renderer` 6 asks for
`vector_tile` 2, which needs protobuf 3, while `flutter_reactive_ble` needs
protobuf 6. Version 4 is the same decoder generated for protobuf 6. Bluetooth
keeps the versions it was built with.

## Consequences

The OpenStreetMap tile servers allow light use with an identifying user agent
and no bulk download, so they are only a backup. `vector_map_tiles` is marked
discontinued in favor of `flutter_mapigrade`, which needs Flutter 3.47. Move to
it, and drop the override, when the project's Flutter version allows it. The map
cannot zoom past `RideMapViewport.maxZoom`, because the vector layer hides itself
above its own maximum.
