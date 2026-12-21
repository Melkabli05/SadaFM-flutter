#!/usr/bin/env bash
# Inspect the actual APK after Gradle completes. This is not a release-signing check.
set -euo pipefail

apk=${1:-build/app/outputs/flutter-apk/app-debug.apk}
application_id=${2:-com.sadafm.mobile}
sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
build_tools=36.0.0

fail() { printf 'APK check failed: %s\n' "$*" >&2; exit 1; }

[[ -n "$sdk" ]] || fail 'Set ANDROID_HOME or ANDROID_SDK_ROOT.'
tools="$sdk/build-tools/$build_tools"
[[ -x "$tools/aapt" && -x "$tools/apksigner" ]] ||
  fail "Install Android build-tools $build_tools."
[[ -s "$apk" ]] || fail "No APK found at $apk."

badging=$("$tools/aapt" dump badging "$apk")
case "$badging" in
  "package: name='$application_id' "*) ;;
  *) fail "The APK application ID is not $application_id." ;;
esac
grep -qx 'application-debuggable' <<< "$badging" ||
  fail 'The APK is not a debug build.'
grep -q "^native-code:.*'arm64-v8a'" <<< "$badging" ||
  fail 'The APK does not contain ARM64 native code.'
"$tools/apksigner" verify --verbose "$apk"
grep -E '^(package:|sdkVersion:|targetSdkVersion:|native-code:)' <<< "$badging"
