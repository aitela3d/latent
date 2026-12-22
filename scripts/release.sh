#!/bin/bash
# Builds a downloadable Latent.dmg for a GitHub release.
# The app is ad-hoc signed (no paid Apple Developer account, so not notarized): on first launch the
# user confirms it once in System Settings → Privacy & Security → Open Anyway.
set -euo pipefail
cd "$(dirname "$0")/.."

OUT=build/release
DERIVED=build/DerivedData.release.noindex
LOG_DIR=build/logs
mkdir -p "$OUT" "$LOG_DIR"

echo "==> Checking content"
python3 -I scripts/validate_content.py --quiet

echo "==> XcodeGen"
xcodegen generate --quiet

echo "==> Building Release (ad-hoc signed, stripped)"
# Stripping removes debug symbols, which also carry absolute build paths of the machine.
if ! xcodebuild -project Latent.xcodeproj -scheme Latent -configuration Release \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath "$DERIVED" \
    CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= \
    DEPLOYMENT_POSTPROCESSING=YES STRIP_INSTALLED_PRODUCT=YES STRIP_STYLE=non-global COPY_PHASE_STRIP=YES \
    build > "$LOG_DIR/release-dmg.log" 2>&1; then
    grep -E "error:" "$LOG_DIR/release-dmg.log" | head -20 || true
    echo "Release build FAILED. Full log: $LOG_DIR/release-dmg.log"
    exit 1
fi

APP="$DERIVED/Build/Products/Release/Latent.app"
codesign --verify --deep --strict "$APP"

echo "==> Checking that no local paths are left in the app"
if grep -rlaF "$HOME" "$APP" > /dev/null 2>&1; then
    grep -rlaF "$HOME" "$APP" | head -5
    echo "FAILED: the app still contains local paths."
    exit 1
fi

echo "==> Packaging"
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
ditto "$APP" "$STAGE/Latent.app"
ln -s /Applications "$STAGE/Applications"
rm -f "$OUT/Latent.dmg"
hdiutil create -volname Latent -srcfolder "$STAGE" -format UDZO -imagekey zlib-level=9 \
    "$OUT/Latent.dmg" -quiet
hdiutil verify "$OUT/Latent.dmg" -quiet

VERSION=$(defaults read "$PWD/$APP/Contents/Info" CFBundleShortVersionString)
echo "Latent $VERSION → $OUT/Latent.dmg ($(du -h "$OUT/Latent.dmg" | cut -f1))"
shasum -a 256 "$OUT/Latent.dmg"
./scripts/clean_builds.sh
