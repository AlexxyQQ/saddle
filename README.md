<div align="center">

<img src="assets/images/logo.png" alt="Saddle logo" width="120" />

# Saddle

**Your scooter's display, made useful.**<br />
Calls, turn directions, music, weather and your own text on a TVS SmartXonnect cluster,
plus ride recording, a service log, and local backup & export. Open source, on-device, no account.

<img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-0EA5E9?style=flat-square" />
<img alt="Flutter 3.44" src="https://img.shields.io/badge/Flutter-3.44-02569B?style=flat-square&logo=flutter&logoColor=white" />
<img alt="Android 7.0+" src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?style=flat-square&logo=android&logoColor=white" />
<img alt="iOS 15+" src="https://img.shields.io/badge/iOS-15%2B-000000?style=flat-square&logo=apple&logoColor=white" />
<img alt="Bluetooth LE" src="https://img.shields.io/badge/Bluetooth-LE-0082FC?style=flat-square&logo=bluetooth&logoColor=white" />

[Screenshots](#screenshots) ·
[Features](#features) ·
[Compatibility](#android-and-ios-compatibility) ·
[Supported vehicles](#supported-vehicles) ·
[Running the app](#running-the-app)

</div>

> [!NOTE]
> Saddle is an independent project. It is **not affiliated with, endorsed by or
> connected to TVS Motor Company**. See [Trademarks](#trademarks).

---

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/dashboard.PNG" width="220" alt="Dashboard" /><br /><sub><b>Dashboard</b></sub></td>
    <td align="center"><img src="docs/screenshots/display-settings.PNG" width="220" alt="Display settings" /><br /><sub><b>Display settings</b></sub></td>
    <td align="center"><img src="docs/screenshots/ride-history.PNG" width="220" alt="Ride history" /><br /><sub><b>Ride history</b></sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/stats.PNG" width="220" alt="Ride stats" /><br /><sub><b>Stats</b></sub></td>
    <td align="center"><img src="docs/screenshots/care.PNG" width="220" alt="Care" /><br /><sub><b>Care</b></sub></td>
    <td align="center"><img src="docs/screenshots/garage.PNG" width="220" alt="Garage" /><br /><sub><b>Garage</b></sub></td>
  </tr>
</table>

## Features

|                         |                                                                                                                  |
| ----------------------- | ---------------------------------------------------------------------------------------------------------------- |
| 📞 **Calls**            | The caller's name on the cluster. Accept or reject from the handlebar buttons (Android).                         |
| 🧭 **Directions**       | Search a place or drop a pin and get turn-by-turn in Saddle on Android and iOS, with the next turn on the cluster. Google Maps turns are also mirrored (Android). |
| 🎵 **Music and text**   | What's playing (line 2 or opt-in native cluster music screen), weather, remaining range, clock, Android unread SMS/social counts, or any text you write. |
| 📊 **Vehicle status**   | Live speed, RPM, gear, ride mode, lean angle, health warnings, tyre readings (Apache 310s), trip counters, track laps and personal bests. |
| 🎛️ **Cluster controls** | Find my vehicle (Bluetooth range) and experimental cluster brightness controls on supported models.              |
| 🚨 **Crash alert**      | Opt-in best-effort crash detection while riding with a 60-second countdown, encrypted emergency contacts and map-link alerts. |
| 🌐 **Languages**        | Switch between system language, English and Nepali in Settings.                                                  |
| 🔌 **Always connected** | Looks for your scooter in the background and connects when you switch it on.                                     |
| 🛣️ **Rides**            | GPS route recording, history with day, week and month summaries, and replay at 0.5x to 4x.                       |
| 🔧 **Care**             | Service intervals, fuel fills, insurance and PUC dates, and a range estimate for clusters that don't report one. |
| 🏍️ **Garage**           | Several bikes, each with its own profile.                                                                        |
| 💾 **Local backup**     | Save and restore a complete copy of your rides, routes, garage, care records and settings on your device, export backup files, and enable automatic local backups. |
| ☁️ **Google Drive**     | Optional cloud backup and restore through your own Google Drive.                                                 |

## Android and iOS compatibility

✅ works &nbsp;·&nbsp; ⚠️ works with limits &nbsp;·&nbsp; ❌ not available

| Capability                                      |                   Android                    |                          iOS                          |
| ----------------------------------------------- | :------------------------------------------: | :---------------------------------------------------: |
| **Minimum OS**                                  |                 7.0 (API 24)                 |                         15.0                          |
| Bluetooth LE link to the cluster                |                      ✅                      |                          ✅                           |
| Background search and auto-reconnect            | ✅ foreground service, restarts after reboot | ✅ pending connect, relaunches after iOS ends the app |
| Custom text lines, clock, trip, odometer, range |                      ✅                      |                          ✅                           |
| Weather on the display                          |                      ✅                      |                          ✅                           |
| Caller on the display                           |              ✅ name and number              |  ⚠️ name if the scooter supports ANCS, else "Unknown"   |
| Accept, end or reject a call from the cluster   |                      ✅                      |                          ❌                           |
| Reject with an SMS                              |                      ✅                      |                          ❌                           |
| Turn-by-turn from Google Maps                   |                      ✅                      |                          ❌                           |
| Turn-by-turn in Saddle, shown on the cluster    |                      ✅                      |   ⚠️ needs location set to **Always** with the screen locked    |
| Now playing (line 2 & opt-in native screen)     |               ✅ any media app               |                ⚠️ Apple Music app only                |
| Unread SMS/social counts & SMS sender           |           ✅ opt-in (counts/sender only)     |       ❌ iOS blocks reading other apps' alerts        |
| Live vehicle status, trips, tyres & track laps  |                      ✅                      |                          ✅                           |
| Find my vehicle & experimental brightness       |                      ✅                      |                          ✅                           |
| Opt-in crash alert                              |   ✅ silent SMS + full-screen alarm alert    | ⚠️ local alert + pre-filled SMS sheet (tap Send)      |
| Language picker (English / Nepali)              |                      ✅                      |                          ✅                           |
| Ride GPS recording                              |                      ✅                      | ⚠️ background starts need location set to **Always**  |
| Ride history, replay and maps                   |                      ✅                      |                          ✅                           |
| Parked spot                                     |                      ✅                      |                          ✅                           |
| Care log, garage, range estimate                |                      ✅                      |                          ✅                           |
| Local backup, export & auto backup              |                      ✅                      |                          ✅                           |
| Google Drive backup (optional)                  |                      ✅                      |                          ✅                           |

## Supported vehicles

Clusters that identify as SmartXonnect, grouped by family:

| Family         | Models                                                         |
| -------------- | -------------------------------------------------------------- |
| Ntorq          | 125 (SmartXonnect LCD, Race XP, Super Squad, Standard, XT TFT) |
| Raider         | 125                                                            |
| Ronin          | Ronin                                                          |
| Apache         | RR 310, RTR 310, 4V, basic variants                            |
| Jupiter / Zest | Jupiter 125 SmartXonnect, Jupiter, Zest 110                    |
| iQube          | iQube, iQube S, iQube ST, Orbiter                              |

## Running the app

### What you need

- **Flutter** matching the version in [`.fvmrc`](.fvmrc) (you can use [FVM](https://fvm.app) or install that Flutter version directly)
- **Android Studio / Android SDK** (for Android) and/or **Xcode + CocoaPods** on macOS (for iOS)
- **A physical phone with Bluetooth LE** (and a supported TVS SmartXonnect cluster for live vehicle connection; the rest of the app also runs on emulators/simulators)

No backend server, Firebase project, or Google Cloud account is required to build or run Saddle.

### Steps

```bash
git clone <this repository> && cd saddle

# 1. Install dependencies and generate code + localization keys
flutter pub get
dart run build_runner build --delete-conflicting-outputs
dart run easy_localization:generate -S assets/translations -s en-GB.json \
  -f keys -O lib/config/constants/gen -o locale_keys.g.dart

# 2. Create local config files from the example templates (git-ignored)
cp env/dev.example.json env/dev.json
bash scripts/firebase_init.sh

# 3. Run on a connected device
flutter run --dart-define-from-file=env/dev.json
```

> [!TIP]
> **Optional Google Drive backup:** The app builds and runs without any Google or Firebase setup (local backup and export work out of the box). If you also want Google Drive backup in your build, add your own Google Cloud OAuth client IDs to `env/dev.json` following [docs/GOOGLE_DRIVE.md](docs/GOOGLE_DRIVE.md).

## Privacy

Rides, routes, the garage, care records and settings stay on your phone. Local backups are stored on your device and exported only when you choose to share or save a file. Saddle has no server of its own and requires no account.

Navigation looks things up online, and says so the first time you use it. The words you type in the search box go to [Photon](https://photon.komoot.io), run by komoot. The start and end points of a route go to [Valhalla](https://valhalla1.openstreetmap.de), run by FOSSGIS e.V. for OpenStreetMap. Saddle sends no search position, no account and no identifier beyond the app name "Saddle". Both services are public and keyless, may throttle heavy use and have no uptime promise. A route that has loaded keeps guiding without a connection. Recent places and your home and work places stay on your phone.

## Credits

- Weather and air quality: [Open-Meteo](https://open-meteo.com), licensed
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- Map data &copy; [OpenStreetMap contributors](https://www.openstreetmap.org/copyright).
  Tiles by [OpenFreeMap](https://openfreemap.org) with the &copy;
  [OpenMapTiles](https://www.openmaptiles.org/) schema and its
  [Positron](assets/map/positron/LICENSE.md) and
  [Dark Matter](assets/map/dark_matter/LICENSE.md) styles.
- Place search by [Photon](https://photon.komoot.io) and routing by
  [Valhalla](https://valhalla1.openstreetmap.de) (FOSSGIS e.V.), both using
  OpenStreetMap data. Found a mistake in the map?
  [Fix the map](https://www.openstreetmap.org/fixthemap).
- Fonts: [JetBrains Mono](assets/fonts/OFL-JetBrainsMono.txt) and
  [Plus Jakarta Sans](assets/fonts/OFL-PlusJakartaSans.txt), SIL Open Font License 1.1.

## Trademarks

"TVS", "Ntorq", "Apache", "Jupiter", "Zest", "Raider", "Ronin", "iQube" and
"SmartXonnect" belong to their owners and are used only to say which displays Saddle
works with. No TVS code or assets are included. Saddle can distract a rider: use it only
where and how the law and common sense allow.

## License

[MIT](LICENSE) &copy; 2026 Aayush Pandey
