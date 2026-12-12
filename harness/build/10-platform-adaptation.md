# Phase 10 — Native platform adaptation

Status: Active. This commit completes the first navigation, confirmation and adaptive-discovery slice. It does not complete the broader Android/iOS release requirements.

## Objective

Keep a single SadaFM Flutter feature tree while adapting navigation and confirmation interactions to each platform and using window width for discovery layout. Audit native lifecycle, audio, permissions and store readiness against current official guidance.

## Completed in this slice

- Added `SadaBottomNavigationBar`, using Material 3 `NavigationBar` on Android and Flutter-team `CupertinoTabBar` on iOS.
- Reused `StatefulShellRoute.indexedStack` and the existing destination labels/icons so platform adaptation does not duplicate routes or lose tab stacks.
- Updated shared confirmations to use `showAdaptiveDialog` and `AlertDialog.adaptive`, with platform-specific destructive action styling.
- Changed live discovery to a two-column room layout at 600 dp available width while preserving the compact single-column list.
- Added platform-adaptation and medium-width discovery widget coverage.
- Updated `DESIGN.md`, `AGENTS.md`, `PLANS.md` and `docs/PLATFORM_READINESS.md` with decisions and verified/unverified boundaries.

## Verification

Executed focused widget suites:

```text
flutter test --no-pub test/platform_adaptation_test.dart test/discovery_pagination_test.dart
All tests passed (10 tests).
```

Full `./scripts/verify.sh` passed structure checks across 145 Dart files, formatting for 146 files with no changes, static analysis and all 114 unit/widget tests. `flutter test --no-pub -d 41021JEKB13319 integration_test/account_journey_test.dart` passed on the USB-connected Pixel 8a running Android 17 (API 37). The integration command built and installed the debug test APK; its service and authentication flow use controlled test responses, not a real account or deployed backend.

The merged Android debug manifest confirms target SDK 36 and min SDK 26. It contains no foreground service or `POST_NOTIFICATIONS` permission; the device reports gesture navigation mode `2`. Three-button navigation was not tested. The build warns that `flutter_webrtc` still applies the legacy Kotlin Gradle Plugin. `python3 scripts/check_release.py` remains fail-closed at 0/102 staging-verified operations, with six inventory operations not integrated.

Flutter lists the Pixel 8a, macOS and Chrome; no iPhone is connected. `xcode-select -p` returns `/Library/Developer/CommandLineTools`; `xcodebuild` and `simctl` are unavailable, so iOS build/simulator/device checks remain blocked by missing Xcode.

## Outstanding platform work

- Verify Android system bars and insets under gesture and three-button navigation on the release target and a medium/expanded window.
- Build and physically test iOS after full Xcode installation.
- Verify real LiveKit interruption, routing, background and reconnection behavior on Android and iOS; do not add an unneeded call framework or foreground service.
- Define reporting/moderation API and operating process; publish support, privacy, community-guideline and external account-deletion resources; complete store disclosures and Apple login-policy review.
- Decide and implement APNs/FCM only with a real push backend contract.
