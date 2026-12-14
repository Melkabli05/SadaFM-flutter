# Phase 10 — Native platform adaptation

Status: Active. Navigation, confirmation, adaptive discovery, explicit audio-output preference and shared accessibility/adaptive foundations are implemented and covered by local widget tests. Physical Android/iOS accessibility and release checks remain open.

## Objective

Keep a single SadaFM Flutter feature tree while adapting navigation and confirmation interactions to each platform and using window width for discovery layout. Audit native lifecycle, audio, permissions and store readiness against current official guidance.

## Completed in this slice

- Added `SadaBottomNavigationBar`, using Material 3 `NavigationBar` on Android and Flutter-team `CupertinoTabBar` on iOS.
- Reused `StatefulShellRoute.indexedStack` and the existing destination labels/icons so platform adaptation does not duplicate routes or lose tab stacks.
- Updated shared confirmations to use `showAdaptiveDialog` and `AlertDialog.adaptive`, with platform-specific destructive action styling.
- Changed live discovery to a two-column room layout at 600 dp available width while preserving the compact single-column list.
- Added platform-adaptation and medium-width discovery widget coverage.
- Added a user-controlled LiveKit speaker/phone-earpiece preference in the active room. Platform routing is hidden where LiveKit reports it is unavailable; wired and Bluetooth outputs keep their default priority, and microphone consent remains independent.
- Reviewed the pinned LiveKit 2.15.0 Flutter guide, initialized WebRTC before app startup, and added a contextual Android Bluetooth permission flow with a phone-audio fallback and settings recovery.
- Added Flutter/go_router restoration scopes for the app router, shell pages and every tab in both production and preview navigation.
- Updated `DESIGN.md`, `AGENTS.md`, `PLANS.md` and `docs/PLATFORM_READINESS.md` with decisions and verified/unverified boundaries.
- Centralized the 360/600/700/840 dp layout thresholds and large-text composition check; discovery layouts now inspect the actual 24 sp font metric instead of scaling a 1 sp sample.
- Applied Flutter's `DisplayFeatureSubScreen` to production and fixture app shells so a hinge does not divide current single-pane routes; pane selection follows LTR/RTL direction.
- Updated shared motion behavior to check both Android `disableAnimations` and iOS `reduceMotion`, including room reactions and the preview chat scroll action.
- Added Flutter Accessibility Guideline tests for Android/iOS target sizes, tap labels and text contrast on 320 dp Arabic high-contrast discovery at 200% text and on the active-room composer with keyboard insets. Added split-hinge direction, discovery-grid, rail threshold and landscape-stage tests.

## Verification

Executed focused widget suites:

```text
flutter test --no-pub test/platform_adaptation_test.dart test/discovery_pagination_test.dart
All tests passed (10 tests).
```

Full `./scripts/verify.sh` passed structure checks across 145 Dart files, formatting for 146 files with no changes, static analysis and all 114 unit/widget tests. `flutter test --no-pub -d 41021JEKB13319 integration_test/account_journey_test.dart` passed on the USB-connected Pixel 8a running Android 17 (API 37). The integration command built and installed the debug test APK; its service and authentication flow use controlled test responses, not a real account or deployed backend.

The merged Android debug manifest confirms target SDK 36 and min SDK 26. It contains no foreground service or `POST_NOTIFICATIONS` permission; the device reports gesture navigation mode `2`. Three-button navigation was not tested. The build warns that `flutter_webrtc` still applies the legacy Kotlin Gradle Plugin. `python3 scripts/check_release.py` remains fail-closed at 0/102 staging-verified operations, with six inventory operations not integrated.

Latest accessibility/adaptive slice: `./scripts/verify.sh` passed source-boundary checks across 170 Dart files, formatting across 171 files (zero changes), analysis and all 165 unit/widget tests. These include the Accessibility Guideline API checks, Arabic RTL discovery at 320 dp/200% text, speaker-stage column reflow, keyboard-inset composer, fold panes and width breakpoints. Large text now limits the live and preview speaker stage to two columns and keeps participant names readable. The preview stage also uses a three-column arrangement at standard phone width. API 35 screenshots at normal and 320 dp/200% sizes are listed in `harness/build-log.md` and are explicitly preview fixtures, not production-service evidence. Pixel 8a native integration was attempted but did not complete at the language-picker step; iOS/VoiceOver remains unverified without full Xcode and an attached iPhone.

Flutter lists the Pixel 8a, macOS and Chrome; no iPhone is connected. `xcode-select -p` returns `/Library/Developer/CommandLineTools`; `xcodebuild` and `simctl` are unavailable, so iOS build/simulator/device checks remain blocked by missing Xcode.

## Follow-up — responsive active-room composition and accessible updates

The active room now switches from its stacked phone layout to a two-pane stage/activity and comments layout at 840 dp. Both layouts keep the same app-scoped `LiveVoice`; the composer stays fixed and retains its draft and focus while resizing. Expansion state is keyed by room. Connection transitions and targeted Micro-Mic invitations use live-region announcements; changing speaker activity does not interrupt screen-reader speech. Speaker names remain available through contextual semantics, and decorative avatars are excluded when adjacent text already identifies the person. The responsive mode is centralized alongside the existing compact and medium window thresholds.

`PATH=/Users/m.el-kabli/.sdkman/candidates/java/current/bin:/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed source-boundary checks, formatting with no changes, static analysis and all 170 unit/widget tests. Coverage includes mode boundaries, speaker live-region policy, targeted invitations, avatar semantics, six phone/tablet/landscape viewport sizes, Arabic RTL, high-contrast themes and resizing an active room from 900 dp to 390 dp and back while preserving its LiveKit session, composer focus and unsent draft.

On the Android API 35 emulator, captured [Rooms discovery](../screenshots/rooms-accessibility-part2-api35.png) at 1080×2400 pixels, 420 dpi, from `main_preview.dart` in local demo mode. Captured the production `LiveRoomScreen` [at expanded width](../screenshots/room-expanded-accessibility-api35-fixture.png) at 1800×2000 pixels, 320 dpi (900×1000 dp), with controlled local room/profile/comment data. The expanded fixture did not contact Auth0 or a backend and did not connect LiveKit. The temporary review entrypoint was removed after capture, and the emulator returned to 1080×2400 pixels / 420 dpi. These screenshots are visual checks, not physical-device or service verification.

The USB Pixel 8a account journey remains blocked at the native language-picker step, so no successful authenticated Rooms session or TalkBack session is claimed. iOS build, simulator and VoiceOver checks remain unavailable because this host has Command Line Tools rather than full Xcode and no attached iPhone. The existing `flutter_webrtc` Kotlin Gradle Plugin compatibility warning remains during Android builds.

## Outstanding platform work

- Verify Android system bars and insets under gesture and three-button navigation on the release target and a medium/expanded window.
- Build and physically test iOS after full Xcode installation.
- Verify real LiveKit interruption, routing, background and reconnection behavior on Android and iOS; do not add an unneeded call framework or foreground service.
- Define reporting/moderation API and operating process; publish support, privacy, community-guideline and external account-deletion resources; complete store disclosures and Apple login-policy review.
- Decide and implement APNs/FCM only with a real push backend contract.

## Follow-up — explicit voice output preference

Added a compact, localized speaker/phone-earpiece toggle to the active-room toolbar. `LiveVoice` owns the async operation and pending/error state; a small `RoomAudioOutputControl` renders the current choice and action. The default adapter uses the existing LiveKit `AudioManager` and explicitly sets `force: false`, so it never overrides wired or Bluetooth routing. Microphone state is not read or mutated by this control.

The focused audio suite covers preference changes, unavailable platforms, concurrent taps, error isolation, a 320 dp Arabic RTL dark layout at 1.7× text, and a 900 dp layout. `./scripts/verify.sh` passed structure checks across 147 Dart files, formatting for 148 files (zero changes), analysis with no findings, and all 121 unit/widget tests. `flutter build apk --no-pub --debug` succeeded; the existing `flutter_webrtc` KGP warning remains.

No live room or deployed service was used, so no physical audio route was switched. Speaker, receiver, wired/Bluetooth priority, interruptions and reconnection still need physical checks on Android and iOS. iOS build verification remains unavailable because this host has no full Xcode installation.

## Follow-up — LiveKit initialization and Bluetooth permission

Both production and preview app entrypoints now initialize LiveKit before `runApp`, enabling the SDK's default WARP and zero-playout-delay initialization. The Android manifest declares the SDK's network/audio permissions and Bluetooth connect permission. After the user taps Join, Android requests the SDK-documented Bluetooth permissions; denying them does not block the room or unmute the microphone. The room provides retry and app-settings recovery and checks permission state when the app resumes.

The focused tests cover permission request scope, permanent denial, non-Android behavior, continued muted room entry after denial, retry, settings-return reconciliation and a 320 dp Arabic RTL dark recovery notice at 1.7× text. `./scripts/verify.sh` passed structure checks across 151 Dart files, formatting for 152 files with no changes, static analysis and all 130 unit/widget tests. The initial Android debug build after adding `permission_handler` could not finish because Gradle artifact downloads stalled or reset. A later build exposed that `permission_handler_android` requires compile SDK 37; the app now compiles against API 37 while keeping `targetSdk` 36 and `minSdk` 26. A fresh APK and merged manifest now build successfully. No live room or headset was available, so Bluetooth route selection was not physically checked; iOS build/device verification remains unavailable because this host has no full Xcode installation.

## Follow-up — process restoration for navigation

Both app routers now enable state restoration at the app, router, shell-page and per-branch levels. Room discovery restores its search query and scroll offset after its first page loads. People restores its search text and scroll offset after the matching result page loads, and reissues the search request. Restored room routes do not restore the app-scoped LiveKit connection or microphone state; a room still presents Join and obtains current membership from the backend. The production account profile editor uses a restorable bottom-sheet route and preserves its form draft. Other forms and OS-driven process termination remain to be implemented and tested separately.

`flutter test --no-pub test/router_restoration_test.dart` passed; `tester.restartAndRestore()` verifies that the People tab remains selected after widget-tree recreation. `PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed structure checks across 152 Dart files, formatting for 153 files (zero changes), analysis with no findings, and all 131 tests. No Android/iOS process-kill, physical-device or staging test was run.

## Follow-up — discovery and People context restoration

Room discovery now restores its query and scroll offset after reloading the first page. The People directory restores its search text, sends the corresponding server query again, and restores the list offset after results arrive. Scroll restoration waits for loaded content before applying the saved offset, avoiding the loading-state clamp. Restored context remains local UI state; room membership, presence and directory results are fetched from their existing services.

`flutter test --no-pub --reporter compact test/discovery_pagination_test.dart test/member_presence_test.dart` passed all 13 focused tests. Targeted `flutter analyze --no-pub` reported no issues. `PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed structure checks across 152 Dart files, formatting for 153 files (zero changes), static analysis, and all 134 unit/widget tests. No OS process-kill, physical-device or staging test was run.

## Follow-up — production profile editor restoration

The account profile editor now opens through a restorable native bottom-sheet route. It restores unsaved name, bio and username fields plus interests, learning goals, availability and timezone. After recreation, the sheet reloads the current member profile as its server baseline and overlays the saved UI draft; a changed username is checked again before Save can become available. Nothing is written to the profile service until the user taps Save.

`flutter test --no-pub --reporter expanded test/profile_details_test.dart` passed all 8 tests, including open-sheet restoration, draft editing and Save submission. `PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed structure checks across 152 Dart files, formatting for 153 files (zero changes), static analysis, and all 134 unit/widget tests. No OS process-kill, physical-device or staging test was run.

## Follow-up — Android compile SDK compatibility

Raised the app's compile SDK to 37 after the Android build reported that `permission_handler_android` requires API 37. The app still targets SDK 36 and supports min SDK 26, so this compile-time change does not opt users into new Android runtime behavior. The merged manifest includes Bluetooth connect for the contextual room permission flow and does not include notification or microphone foreground-service permissions.

`PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle flutter build apk --no-pub --debug` succeeded and produced `build/app/outputs/flutter-apk/app-debug.apk`. `PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed structure checks across 152 Dart files, formatting for 153 files (zero changes), analysis and all 134 unit/widget tests. The merged manifest confirms target SDK 36 and min SDK 26. Flutter reported the existing `flutter_webrtc` Kotlin Gradle Plugin warning. No Android device was attached for installation or physical interaction; iOS build/device verification remains unavailable on this host.
