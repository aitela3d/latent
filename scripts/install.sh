#!/bin/bash
# Builds Latent in Release and installs it to /Applications, replacing the old copy.
# User data lives in the app's container (~/Library/Containers/app.latent.Latent), so it survives.
set -euo pipefail
cd "$(dirname "$0")/.."

LOG_DIR=build/logs
mkdir -p "$LOG_DIR"

echo "==> Checking content"
python3 -I scripts/validate_content.py --quiet

echo "==> XcodeGen"
xcodegen generate --quiet

echo "==> Building Release (about a minute)"
if ! xcodebuild -project Latent.xcodeproj -scheme Latent -configuration Release \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData.noindex -allowProvisioningUpdates \
    build > "$LOG_DIR/release.log" 2>&1; then
    grep -E "error:" "$LOG_DIR/release.log" | head -20 || true
    echo "Release build FAILED. Full log: $LOG_DIR/release.log"
    exit 1
fi

APP="build/DerivedData.noindex/Build/Products/Release/Latent.app"
DEST="/Applications/Latent.app"

if pgrep -x Latent > /dev/null; then
    echo "==> Quitting the running Latent"
    osascript -e 'tell application id "app.latent.Latent" to quit' || true
    for _ in $(seq 1 20); do
        pgrep -x Latent > /dev/null || break
        sleep 0.25
    done
fi

echo "==> Installing to $DEST"
rm -rf "$DEST"
ditto "$APP" "$DEST"
# Register with Launch Services so Launchpad and Spotlight pick up the new copy.
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$DEST" || true

./scripts/clean_builds.sh

echo "Installed Latent $(defaults read "$DEST/Contents/Info" CFBundleShortVersionString) to $DEST"
