#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/check_structure.py
command -v flutter >/dev/null || { echo 'Flutter SDK missing; verification blocked.' >&2; exit 1; }
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
