#!/usr/bin/env bash
# Rewrites the golden PNGs in test/golden/goldens and prints where they are.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter test test/golden --update-goldens
echo "Golden PNGs: $(pwd)/test/golden/goldens"
