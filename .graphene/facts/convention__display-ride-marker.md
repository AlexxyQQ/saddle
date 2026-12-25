---
category: convention
subject: display-ride-marker
---

Line two of the scooter display carries a ride marker from lib/core/services/vehicle/domain/ride_marker.dart: 'R' = recording, 'R G' = recording with GPS fix. The user asked for 'R-G', but TextFrames.displayText only passes A-Z a-z 0-9 and space and turns anything else into 'X', so a hyphen would show as 'RXG'. Any text sent to the display must avoid punctuation.
