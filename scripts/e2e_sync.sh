#!/bin/bash
# Proof that the Mac app and the phone version share progress: the Mac code (as a test) and the built web app
# (in WebKit) exchange answers through a local server that behaves like GitHub. No key, no network.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/logs
PORT=4199
(cd web && npx vite build > ../build/logs/web-build.log 2>&1)
node web/e2e/hub-server.ts $PORT & HUB=$!
trap 'kill $HUB' EXIT
(cd web && HUB=http://127.0.0.1:$PORT npx playwright test mac > ../build/logs/e2e-web.log 2>&1) & WEB=$!
xcodegen generate --quiet
TEST_RUNNER_LATENT_HUB=http://127.0.0.1:$PORT xcodebuild -project Latent.xcodeproj -scheme Latent -configuration Debug \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData.noindex -allowProvisioningUpdates \
    -only-testing:LatentTests/SyncEndToEndTests test > build/logs/e2e-mac.log 2>&1 & MAC=$!
wait $WEB || { kill $MAC || true; tail -40 build/logs/e2e-web.log; exit 1; }
wait $MAC || { grep -E "✘|error:" build/logs/e2e-mac.log | head -20; exit 1; }
grep -E "Test run with" build/logs/e2e-mac.log | tail -1
tail -1 build/logs/e2e-web.log
./scripts/clean_builds.sh
