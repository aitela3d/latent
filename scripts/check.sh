#!/bin/bash
# Everything that must pass before an item is "done" (CLAUDE.md): content validator,
# Debug build with tests, no warnings in our own code, and the phone version with its tests.
set -euo pipefail
cd "$(dirname "$0")/.."

LOG_DIR=build/logs
mkdir -p "$LOG_DIR"

echo "==> Content validator"
python3 -I scripts/validate_content.py --quiet

echo "==> XcodeGen"
xcodegen generate --quiet

# The phone version checks itself while Xcode builds.
echo "==> Phone version (web/): types, tests, build"
[ -d web/node_modules ] || (cd web && npm ci --silent)
(cd web && npm test --silent && npm run build --silent) > "$LOG_DIR/web.log" 2>&1 & WEB=$!

echo "==> Build and tests"
if ! xcodebuild -project Latent.xcodeproj -scheme Latent -configuration Debug \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData.noindex -allowProvisioningUpdates \
    test > "$LOG_DIR/test.log" 2>&1; then
    grep -E "error:|failed|FAILED|✘" "$LOG_DIR/test.log" | head -40 || true
    echo "Build or tests FAILED. Full log: $LOG_DIR/test.log"
    exit 1
fi
grep -E "Test run with|Executed .* tests" "$LOG_DIR/test.log" | tail -2 || true

if ! wait $WEB; then
    grep -vE "✓" "$LOG_DIR/web.log" | tail -40
    echo "Phone version FAILED. Full log: $LOG_DIR/web.log"
    exit 1
fi
grep -E "Tests +[0-9]|built in" "$LOG_DIR/web.log" || true

echo "==> Warnings in our code"
ROOT="$(pwd)"
WARNINGS=$(grep -E "^${ROOT}/(Latent|LatentTests)/.*warning:" "$LOG_DIR/test.log" | sort -u || true)
if [ -n "$WARNINGS" ]; then
    echo "$WARNINGS"
    echo "Warnings found in our code."
    exit 1
fi

./scripts/clean_builds.sh
echo "All checks passed."
