#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
for environment in dev staging prod; do
  if [[ ! -f "env/$environment.json" && -f "env/$environment.json.example" ]]; then
    cp "env/$environment.json.example" "env/$environment.json"
  fi
done

flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
flutter analyze --fatal-infos
flutter test --dart-define-from-file=env/dev.json --coverage --exclude-tags golden
dart run tool/check_coverage.dart coverage/lcov.info
gitleaks detect --no-banner
