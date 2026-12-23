#!/bin/bash
# Makes the examples that keep the web app's engine equal to the Mac app's: the Swift code computes cards,
# queues, masked gists, study days and search results, and both test suites check themselves against them.
# Run it after changing Scheduler, CardLog, QueueBuilder, AnswerMask, SearchIndex or the content.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
FSRS="$ROOT/build/DerivedData.noindex/SourcePackages/checkouts/swift-fsrs"
[ -d "$FSRS" ] || { echo "Run ./scripts/check.sh once first (it downloads the FSRS package)"; exit 1; }

PACKAGE="$ROOT/build/fixtures.noindex"
SOURCES="$PACKAGE/Sources/fixtures"
rm -rf "$SOURCES"; mkdir -p "$SOURCES"
ln -sf "$FSRS" "$PACKAGE/swift-fsrs"
cat > "$PACKAGE/Package.swift" <<'P'
// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "fixtures", platforms: [.macOS("15.0")],
    dependencies: [.package(path: "swift-fsrs")],
    targets: [.executableTarget(name: "fixtures", dependencies: [.product(name: "FSRS", package: "swift-fsrs")])])
P
for file in Latent/Content/Models/*.swift Latent/Content/*.swift Latent/SRS/*.swift Latent/Sync/SyncRecord.swift \
    Latent/Sync/CardLog.swift Latent/Sync/GitHubClient.swift Latent/Study/AnswerMask.swift Latent/Study/QuizBuilder.swift Latent/Persistence/SchemaV1.swift \
    Latent/L10n/*.swift scripts/fixtures/main.swift; do
    ln -s "$ROOT/$file" "$SOURCES/$(basename "$file")"
done
grep -q "enum StudyMode" "$SOURCES"/*.swift || echo 'enum StudyMode: String, Codable, Sendable { case intro, classic, quiz, expansion, match }' > "$SOURCES/StudyMode.swift"
swift run -q --package-path "$PACKAGE" -c release fixtures "$ROOT/Resources/Content" "$ROOT/web/tests/fixtures"
