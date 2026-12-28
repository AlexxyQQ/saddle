#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

ENV_FILE="env/prod.json"
DRY_RUN=0
SKIP_ANDROID=0
SKIP_IOS=0
CUSTOM_TAG=""

usage() {
  cat <<'EOF'
Usage: bash scripts/build_and_publish.sh [options]

Builds a release-signed Android APK and an unsigned iOS IPA locally,
then publishes both to a GitHub release via the GitHub CLI (gh).

Options:
  --env <path>      Env JSON for --dart-define-from-file (default: env/prod.json)
  --tag <tag>       GitHub release tag (default: v<version>+<build> from pubspec.yaml)
  --skip-android    Skip building the signed Android APK
  --skip-ios        Skip building the unsigned iOS IPA
  --dry-run         Validate setup and show what would run without building or uploading
  -h, --help        Show this help
EOF
}

die() {
  echo "Error: $*" >&2
  exit 1
}

while [ $# -gt 0 ]; do
  case "$1" in
    --env)
      [ $# -ge 2 ] || die "--env requires a file path"
      ENV_FILE="$2"
      shift 2
      ;;
    --tag)
      [ $# -ge 2 ] || die "--tag requires a tag name"
      CUSTOM_TAG="$2"
      shift 2
      ;;
    --skip-android) SKIP_ANDROID=1; shift ;;
    --skip-ios) SKIP_IOS=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown option: $1 (run with --help)" ;;
  esac
done

[ "$SKIP_ANDROID" = 0 ] || [ "$SKIP_IOS" = 0 ] || die "Nothing to build (both Android and iOS skipped)."

RAW_VERSION="$(awk '/^version:[[:space:]]*/ { print $2; exit }' pubspec.yaml)"
[ -n "$RAW_VERSION" ] || die "Could not read version from pubspec.yaml"

APP_VERSION="${RAW_VERSION%%+*}"
BUILD_NUMBER="${RAW_VERSION#*+}"
[ "$BUILD_NUMBER" != "$RAW_VERSION" ] || BUILD_NUMBER="1"
TAG="${CUSTOM_TAG:-v${RAW_VERSION}}"
BASE_NAME="saddle-${APP_VERSION}-${BUILD_NUMBER}"

OUT_DIR="$ROOT/build/release"
APK_OUT="$OUT_DIR/${BASE_NAME}.apk"
IPA_OUT="$OUT_DIR/${BASE_NAME}-unsigned.ipa"
SUMS_OUT="$OUT_DIR/SHA256SUMS.txt"

command -v flutter >/dev/null 2>&1 || die "flutter is not on PATH"
command -v git >/dev/null 2>&1 || die "git is not on PATH"
[ -f "$ENV_FILE" ] || die "$ENV_FILE is missing (copy from env/prod.example.json)"

if [ "$SKIP_ANDROID" = 0 ]; then
  [ -f android/key.properties ] || die "android/key.properties is missing (required to sign the release APK)"
fi

if [ "$SKIP_IOS" = 0 ]; then
  [ "$(uname -s)" = "Darwin" ] || die "Building an iOS IPA requires macOS and Xcode (use --skip-ios elsewhere)"
  command -v zip >/dev/null 2>&1 || die "zip is not on PATH"
fi

# Fail closed: a release must never ship the placeholder Firebase config that
# scripts/firebase_init.sh creates. Run `flutterfire configure` first.
for f in \
  android/app/google-services.json \
  ios/Runner/GoogleService-Info.plist \
  firebase.json \
  lib/config/firebase/firebase_options.dart; do
  [ -f "$f" ] || die "$f is missing (run 'flutterfire configure'; never ship placeholder Firebase config)"
  ! grep -q 'YOUR_' "$f" || die "$f still contains YOUR_ placeholders (run 'flutterfire configure')"
done

# The release tag must point at exactly what was built: clean tree, HEAD on the remote.
[ -z "$(git status --porcelain)" ] || die "Working tree is not clean; commit or stash changes before releasing"
RELEASE_SHA="$(git rev-parse HEAD)"
git fetch --quiet origin 2>/dev/null || echo "Warning: could not fetch origin; push check uses cached remote refs" >&2
[ -n "$(git branch -r --contains "$RELEASE_SHA" 2>/dev/null)" ] || die "HEAD ($RELEASE_SHA) is not pushed to any remote branch; push it first"

if [ "$DRY_RUN" = 0 ]; then
  command -v gh >/dev/null 2>&1 || die "GitHub CLI (gh) is not installed (brew install gh && gh auth login)"
  gh auth status >/dev/null 2>&1 || die "GitHub CLI is not authenticated (run: gh auth login)"
fi

echo "Release tag : $TAG"
echo "Env file    : $ENV_FILE"
echo "Android APK : $([ "$SKIP_ANDROID" = 0 ] && echo "$APK_OUT" || echo "skipped")"
echo "iOS IPA     : $([ "$SKIP_IOS" = 0 ] && echo "$IPA_OUT" || echo "skipped")"

if [ "$DRY_RUN" = 1 ]; then
  echo "Dry run complete — all prerequisites look good."
  exit 0
fi

echo ""
echo "==> Running code generation..."
flutter pub get --enforce-lockfile
dart run build_runner build --delete-conflicting-outputs
dart run easy_localization:generate \
  -S assets/translations -s en-GB.json -f keys \
  -O lib/config/constants/gen -o locale_keys.g.dart

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

ASSETS=()

verify_apk_signed() {
  local apk="$1"
  local cert_info=""
  local apksigner_bin=""

  if [ -d "${ANDROID_HOME:-$HOME/Library/Android/sdk}/build-tools" ]; then
    apksigner_bin="$(find "${ANDROID_HOME:-$HOME/Library/Android/sdk}/build-tools" -name apksigner 2>/dev/null | sort -V | tail -n 1 || true)"
  fi

  if [ -n "$apksigner_bin" ]; then
    cert_info="$("$apksigner_bin" verify --print-certs "$apk")" || die "APK signature verification failed"
  elif command -v keytool >/dev/null 2>&1; then
    cert_info="$(keytool -printcert -jarfile "$apk")" || die "APK certificate inspection failed"
  else
    die "Neither apksigner nor keytool found to verify APK signature"
  fi

  echo "$cert_info" | grep -qi "Android Debug" && die "Refusing to publish: APK is signed with the debug key"
  echo "$cert_info" | head -n 4
}

if [ "$SKIP_ANDROID" = 0 ]; then
  echo ""
  echo "==> Building signed Android APK..."
  flutter build apk --release \
    --obfuscate \
    --split-debug-info=build/symbols/android \
    --dart-define-from-file="$ENV_FILE"

  cp build/app/outputs/flutter-apk/app-release.apk "$APK_OUT"
  echo "==> Verifying APK signature..."
  verify_apk_signed "$APK_OUT"
  ASSETS+=("$APK_OUT")
fi

if [ "$SKIP_IOS" = 0 ]; then
  echo ""
  echo "==> Building unsigned iOS IPA..."
  flutter build ios --release --no-codesign \
    --obfuscate \
    --split-debug-info=build/symbols/ios \
    --dart-define-from-file="$ENV_FILE"

  APP_BUNDLE="$ROOT/build/ios/iphoneos/Runner.app"
  [ -d "$APP_BUNDLE" ] || die "Expected $APP_BUNDLE after flutter build ios"

  STAGE_DIR="$(mktemp -d)"
  trap 'rm -rf "$STAGE_DIR"' EXIT
  mkdir -p "$STAGE_DIR/Payload"
  cp -R "$APP_BUNDLE" "$STAGE_DIR/Payload/Runner.app"
  (cd "$STAGE_DIR" && zip -qry "$IPA_OUT" Payload)
  rm -rf "$STAGE_DIR"
  trap - EXIT
  ASSETS+=("$IPA_OUT")
fi

echo ""
echo "==> Generating SHA-256 checksums..."
(cd "$OUT_DIR" && shasum -a 256 ./* > "$(basename "$SUMS_OUT")")
ASSETS+=("$SUMS_OUT")
cat "$SUMS_OUT"

NOTES="$(cat <<EOF
## Downloads

- **Android (signed APK):** \`${BASE_NAME}.apk\` — open on your Android device to install.
- **iOS (unsigned IPA):** \`${BASE_NAME}-unsigned.ipa\` — re-sign and install with Sideloadly, AltStore, or LiveContainer.
- **Checksums:** \`SHA256SUMS.txt\`
EOF
)"

echo ""
echo "==> Publishing GitHub release $TAG..."
if gh release view "$TAG" >/dev/null 2>&1; then
  gh release upload "$TAG" "${ASSETS[@]}" --clobber
  echo "Updated existing GitHub release $TAG."
else
  gh release create "$TAG" "${ASSETS[@]}" \
    --target "$RELEASE_SHA" \
    --title "Saddle $TAG" \
    --notes "$NOTES" \
    --generate-notes
  echo "Created GitHub release $TAG."
fi
