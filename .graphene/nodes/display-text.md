---
type: subsystem
summary: What goes on the cluster text lines: template tokens, pinned display, music paging, ride marker, 17-char sanitising.
entry_points:
  - lib/core/services/vehicle/data/reactive_ble_vehicle_link.dart
  - lib/core/services/vehicle/domain/enums/display_token.dart
  - lib/core/services/vehicle/data/helpers/display_template_values.dart
  - lib/features/vehicle_settings/presentation/enums/display_line_preset.dart
covers:
  - lib/core/services/vehicle/domain/display_template.dart
  - lib/core/services/vehicle/data/helpers/display_template_values.dart
  - lib/core/services/vehicle/data/helpers/pinned_display_text.dart
  - lib/core/services/vehicle/data/helpers/text_frames.dart
  - lib/core/services/vehicle/data/helpers/music_line.dart
  - lib/core/services/vehicle/domain/ride_marker.dart
  - lib/features/vehicle_settings/presentation/formatters/display_line_preview.dart
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: vehicle-link type: depends_on reason: Text is written through IVehicleLink.send from _writeDisplayText
  - to: weather type: related_to reason: Writes ambient conditions that feed {temp}, {weather}, {aqi}, {place} tokens
  - to: garage-vehicle-settings type: related_to reason: Edits the rider name, lines and pinned display
---

- Line two is chosen in this order: pinned display, range text, rendered template; the ride marker ' R' or ' R G' is appended while recording (reactive_ble_vehicle_link.dart:892-975). Text is held during navigation, calls and the care flash. Everything outside A-Z a-z 0-9 and space is sent as 'X'. <!-- id:652e -->
- Template syntax is {token} or {a|b} fallbacks. DisplayToken.whatsapp has no value source and appears only as '2' in the settings preview. Only seven presets (range, time, odo, trip, fuel, mileage, temp) are offered as chips; other tokens work only if typed. Adding a token touches DisplayToken, DisplayTemplateValues.build and display_line_preview.dart. <!-- id:c2f7 -->
