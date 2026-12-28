#!/usr/bin/env bash
# Build the dev debug APK, install it and run Maestro.
#   bash scripts/maestro.sh [--no-build] [maestro test args/flows...]
# Android only (iOS: see docs/MAESTRO.md). Needs: flutter, adb, maestro.
set -euo pipefail
cd "$(dirname "$0")/.."

BUILD=1
[ "${1:-}" = "--no-build" ] && { BUILD=0; shift; }
APK=build/app/outputs/flutter-apk/app-debug.apk
APP_ID="${APP_ID:-com.aayushpandey.saddle}"
ADB=(adb)
if [ -n "${ANDROID_SERIAL:-}" ]; then
  ADB=(adb -s "$ANDROID_SERIAL")
fi

for bin in maestro adb; do
  command -v "$bin" >/dev/null || { echo "error: '$bin' not found on PATH (see docs/MAESTRO.md)" >&2; exit 1; }
done
"${ADB[@]}" get-state >/dev/null 2>&1 || { echo "error: no Android emulator/device (run 'adb devices')" >&2; exit 1; }

[ ! -f scripts/firebase_init.sh ] || bash scripts/firebase_init.sh >/dev/null  # placeholder Firebase config if absent
if [ "$BUILD" = 1 ]; then
  command -v flutter >/dev/null || { echo "error: 'flutter' not found" >&2; exit 1; }
  [ -f env/dev.json ] || { echo "error: env/dev.json missing (copy env/dev.example.json to env/dev.json)" >&2; exit 1; }
  flutter build apk --debug --dart-define-from-file=env/dev.json
fi
[ -f "$APK" ] || { echo "error: $APK missing; run without --no-build" >&2; exit 1; }
"${ADB[@]}" install -r "$APK"

MAESTRO_ARGS=(-e "APP_ID=$APP_ID")
if [ -n "${ANDROID_SERIAL:-}" ]; then
  MAESTRO_ARGS=(--device "$ANDROID_SERIAL" "${MAESTRO_ARGS[@]}")
fi

maestro test "${MAESTRO_ARGS[@]}" "${@:-.maestro/flows}"
