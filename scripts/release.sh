#!/bin/sh
# Builds the Release app, zips it and publishes it as a GitHub release tagged
# v<MARKETING_VERSION from project.yml>, on the current commit. That commit
# must be committed and pushed. The app is signed to run locally only, so a
# downloaded copy needs Open Anyway once, in System Settings > Privacy &
# Security.
set -e
cd "$(dirname "$0")/.."
git diff --quiet HEAD || { echo "Uncommitted changes: commit first." >&2; exit 1; }
version=$(sed -nE 's/^ *MARKETING_VERSION: "(.*)"/\1/p' project.yml)
xcodegen
xcodebuild build -scheme Timekeep -configuration Release -destination 'platform=macOS' -derivedDataPath build -quiet
rm -f build/Timekeep.app.zip
ditto -c -k --keepParent build/Build/Products/Release/Timekeep.app build/Timekeep.app.zip
gh release create "v$version" build/Timekeep.app.zip --target "$(git rev-parse HEAD)" --title "v$version" --generate-notes
