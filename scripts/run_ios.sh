#!/usr/bin/env bash
# Runs Saddle on an iPhone: scripts/run_ios.sh <dev|staging|prod> [flutter run options]
#   scripts/run_ios.sh dev              debug
#   scripts/run_ios.sh prod --release   release
set -euo pipefail
cd "$(dirname "$0")/.."

flavor="${1:-}"
if [ -z "$flavor" ] || [ ! -f "env/$flavor.json" ]; then
  echo "usage: scripts/run_ios.sh <dev|staging|prod> [flutter run options] (needs env/<flavor>.json)" >&2
  exit 64
fi
shift

PATH="$PWD/scripts/ios:$PATH" exec flutter run --dart-define-from-file="env/$flavor.json" "$@"
