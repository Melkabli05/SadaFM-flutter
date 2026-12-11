#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
command -v flutter >/dev/null || { echo 'Install Flutter stable first: https://docs.flutter.dev/get-started/install'; exit 1; }
if [[ ! -d android || ! -d ios || ! -d web ]]; then
  temp=$(mktemp -d)
  trap 'rm -rf "$temp"' EXIT
  flutter create --platforms=android,ios,web --org com.sadafm --project-name sadafm_mobile "$temp/sadafm_mobile"
  for platform in android ios web; do
    if [[ ! -d "$platform" ]]; then cp -R "$temp/sadafm_mobile/$platform" .; fi
  done
  if [[ ! -f .metadata ]]; then cp "$temp/sadafm_mobile/.metadata" .; fi
fi
flutter pub get
flutter gen-l10n
dart format lib test
flutter analyze
flutter test
