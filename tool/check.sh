#!/usr/bin/env bash
# Format, analyze and test the whole workspace. Run from anywhere.
set -euo pipefail
cd "$(dirname "$0")/.."

flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed apps packages providers
flutter analyze
(cd packages/core && dart test)
(cd packages/provider_sdk && dart test)
(cd packages/storage && dart test)
(cd providers/github && dart test)
(cd apps/devdock && flutter test)
