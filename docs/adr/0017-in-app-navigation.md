# 0017. In-app turn-by-turn navigation

Saddle could only mirror Google Maps turns, and only on Android. This adds its
own navigation on both platforms and sends the turns to the cluster through the
existing navigation session. No scooter or phone was available, so nothing below
has run on hardware.

## Services

Both are keyless and based on OpenStreetMap. Their policies were read on
2026-12-25 and a live check of three requests between two public squares in
Kathmandu returned real data.

- **Routing: Valhalla** at `valhalla1.openstreetmap.de`, costing `motor_scooter`.
  It falls under the FOSSGIS terms: an identifying User-Agent for the app, no
  more than 1 request per second for routing, no bulk use, attribution with a
  fix-the-map link, and no more than 2 download connections. The Valhalla
  README asks apps to tell the maintainers and send `X-Client-Id`. The header is
  sent. Telling the maintainers still has to be done by the project owner.
- **Search: Photon** at `photon.komoot.io`. The terms say to be fair and that
  heavy use is throttled, with no guarantee.
- Both are public instances. If either stops permitting this use, the base URLs
  in `ApiConstants` are the only thing to change, and a self-hosted or other
  keyless instance fits without code changes.

How the policies are met: each service has its own `RequestPacer` (1 second
between requests), the search box debounces 500 ms and needs 3 characters, the
User-Agent is the generic app name and nothing else, and nothing is requested in
bulk. The search sends no position, because Photon's bias is left out. Route
coordinates are rounded to 5 decimals (about 1 m). The Photon `lang` is sent only
for the four languages its public instance supports. A first-use card names both
services and what they receive, and the search field stays disabled until it is
accepted. Attribution is shown on the map and under the search.

## Guidance

- Location reuses the ride recorder's stream and its Android foreground
  notification and iOS background mode through `IRidePlaceDataSource`. No native
  code changed. Two location streams can run at once; this is untested.
- Progress is the nearest point on the route inside a moving window, widened when
  more than 150 m away. The next maneuver, distance to it, and remaining
  distance and time come from the route.
- Off route means the lateral distance minus the fix accuracy is above 50 m for
  at least 3 fixes and 5 s. Fixes worse than 100 m accuracy are ignored.
- Rerouting starts at most every 15 s, doubling after each failure up to 60 s.
  With no data the last route keeps guiding and the state says so.
- Arrival is within the fix accuracy, held between 25 m and 60 m.
- The traffic side is not assumed, because Nepal drives on the left. A roundabout
  is shown by the angle between the way in and the way out.
- A route is held in memory only. Closing the app ends guidance.

## Display

The tracker produces `NavStep` values and hands them to
`INavigationSession.guide`. While guidance is on, Google Maps notices are
ignored, so in-app turns win. `endGuidance` clears the display the way a Maps
stop does. Calls still take priority, and resend and pinning rules are unchanged.
The turn-by-turn setting still applies and is now shown on iOS with its own
copy.

## Map code

The tiles, styles, attribution and the basemap cubit moved from analytics to
`core/services/map` and `core/presentation/map`. Names are unchanged.

## Left out

Stops, alternative routes, a search bias, reverse lookup of a dropped pin,
keeping a route across an app restart, and spoken directions.
