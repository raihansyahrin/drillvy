#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
flutter analyze --fatal-infos
flutter test --coverage --exclude-tags golden
dart run tool/check_coverage.dart coverage/lcov.info
gitleaks detect --no-banner
