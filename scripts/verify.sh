#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/check_structure.py
command -v flutter >/dev/null || { echo 'Flutter SDK missing; verification blocked.' >&2; exit 1; }
# Use the committed resolution in both CI and local checks. Offline mode
# is useful for a pre-populated cache; missing dependencies still fail.
pub_args=(--enforce-lockfile)
if [[ "${SADA_PUB_OFFLINE:-0}" == 1 ]]; then
  pub_args+=(--offline)
fi
flutter pub get "${pub_args[@]}"
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --no-pub
flutter test --no-pub
