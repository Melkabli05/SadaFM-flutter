# Native production-readiness audit — 2026-12-20

Baseline: draft Flutter PR #3, published head 209655e. This is a local source and tooling audit, not store certification. Scope: native Android/iOS, Ocean & Coral, web-mobile feature/interaction parity; no embedded web UI. The supplied early-2025 dependency list is stale.

## 0. Assumptions and gates

Keep Android API 26 and iOS 15.0 floors pending a real resolved native build; test the effective minimum and current/previous releases. Phones 320–430 logical px, medium windows 600–839, expanded >=840, tablet/fold/landscape. English/French/Arabic and non-linear scaling. Continue one feature tree, no new backend contract or production access. Auth0 browser-based PKCE is authentication only, not a WebView. Transitive federated Web implementations in pubspec.lock are not selected by native plugin registration; verify the APK/IPA rather than deleting transitive packages. No direct web-only imports were found in lib/test/integration_test.

Flutter release registry (https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json) reported stable 3.50.3 (Dart 3.14.3, DevTools 2.61.0, revision 493b58a7f9). SDK installed and confirmed. CI already pins 3.50.3. Android AGP 9.3.1, Gradle 9.5.0, declared KGP 2.4.20 (app uses built-in Kotlin), Java 17, compileSdk 37, targetSdk Flutter default 36, minimum 26. These exceed Flutter 3.50's documented minimum AGP 9.1.1 / Gradle 9.3.1 / optional KGP 2.4.10. iOS Xcode project sets 15.0 and Swift language mode 5; the Auth0, Firebase and image picker locked Swift manifests also declare iOS 15. Flutter uses SwiftPM by default since 3.44. Do not arbitrarily raise iOS minimum or switch compiler mode before macOS resolution. No Xcode or attached device in this Linux workspace; Android build needs a functioning Gradle/Maven runner. Previous CI 50626203061 failed without steps or logs (earlier billing failure confirmed). Release audit is 0/130 staging-verified operations; only test accounts/isolated staging may change that.

## 1. Version inventory and upgrade order

Exact latest stable values from pub.dev /api/packages/* JSON (published UTC dates), checked against locked sources and licenses. Both = Android and iOS supported; SDK/Dart-only libraries run on both. UI accessibility is design-library/native-control capability, not certification. Backend libraries expose no UI (N/A); the application owns actionable error/permission feedback. The official standalone 1.x UI packages are recent distribution packages backed by mature Flutter design-library code. Recent releases require regression testing, not automatic rejection.

| Package | Baseline -> target | Last release | License | Platforms | Maturity/accessibility |
|---|---|---|---|---|---|
| material_ui | 1.13.0 -> 1.14.0 | 2026-12-14 | BSD-3 | Both | official, new M3E components; semantics/focus, manual test |
| cupertino_ui | 1.1.8 | 2026-12-07 | BSD-3 | Both | official mature origins; native-style semantics |
| go_router | 17.5.0 -> 18.2.1 | 2026-12-14 | BSD-3 | Both | mature official; shell semantics/back |
| flutter_riverpod | 3.5.0 | 2026-11-06 | MIT | Both | mature; N/A |
| livekit_client | 2.15.0 | 2026-12-04 | Apache-2 | Both | established; audio-state semantics app-owned |
| auth0_flutter | 3.2.0 | 2026-11-06 | Apache-2 | Both | vendor; OS browser accessibility + app errors |
| firebase_core | 5.3.0 | 2026-12-14 | BSD-3 | Both | official; N/A |
| firebase_messaging | 17.2.0 | 2026-12-14 | BSD-3 | Both | official; native notifications and permissions |
| image_picker | 1.2.4 | 2026-10-06 | BSD-3 / third-party Apache-2 notices | Both | official OS picker, cancellation/recovery tests |
| permission_handler | 13.1.1 | 2026-12-07 | MIT | Both | established OS permission UI |
| flag | 7.1.0 | 2026-10-13 | BSD-2 | Both | established SVGs, app labels/non-spoiling clues |
| http | 1.7.0 | 2026-12-10 | BSD-3 | Both | Dart team; N/A |
| intl | 0.20.3 | 2026-06-25 | BSD-3 | Both | SDK-aligned locale/RTL |
| flutter_lints | 6.0.0 | 2025-05-27 | BSD-3 | Dev | official analysis rules |
| flutter_localizations/flutter_test/integration_test | SDK | 2026-12-10 | BSD-3 | Both | official locale and test libraries |

Risk-order implementation:
1. Confirm pinned SDK, baseline tests and existing contracts. Already migrated application imports and generated delegates; grep finds zero legacy direct Material/Cupertino imports. For old code only, run dart fix --apply --code=migrate_design_widgets; use package:material_ui/material_ui.dart / package:cupertino_ui/cupertino_ui.dart. Add compatibility bridge only around an actual legacy widget subtree, with matching old/new theme/localization; do not globally introduce dual widget hierarchies.
2. go_router 18.2.1: v18 migrated to standalone design libs (minimum Flutter 3.44/Dart 3.12); 18.0.2 repairs shell semantics, 18.1.4 system back after branch switching. v17 observer forwarding default already used; verify nested routes, account gate, restoration, pop gestures, notification taps, shell preservation. Router instances are provider-owned (lib/app/live_router.dart:39–72).
3. material_ui 1.14.0: new FAB/text variant, LoadingIndicator and Typography.material2025; alert action-only padding changed. Preserve web brand colors and Sada-specific compact text roles; test all locales, reduced motion, high contrast and screen layout. Cupertino 1.1.8 already includes back-button assertion and text-toolbar fix.
4. Native-risk dependencies already current: Riverpod 3 uses Ref/Notifier, auto retry/disposal and legacy ChangeNotifier provider import boundaries; avoid ref access after disposal, explicitly review default retries. Auth0 3 changed error codes, SSO expiresAt, removed inline MFA and default min TTL 60s; native Android 4.x/Swift 3.x; clearAll can replace combined credential/key cleanup after verify migration and refresh. Preserve native DPoP: lib/features/auth/data/native_auth.dart:52–120 requires DPoP and verifies subject, not ordinary Bearer; confirm exact Auth0 token contract on staging. LiveKit 2.15 enables continuous ICE gathering, WARP and zero playout delay by default, lossy packets are not retransmitted, reconnect semantics and native WebRTC interruption fixes; test Wi-Fi -> cellular and permissions, not downgrade. Firebase 5/17 updates iOS SDK 13.3 and AGP built-in Kotlin; FID registration API replaces deprecated token APIs, but retained token path is deliberate until backend supports FID. No auth/FCM contract changes during UI upgrade.
5. Full source verification on each slice; native Android/iOS build and install on exact SHA are separate hard gates (no speculative lockfile). Keep exact lockfile committed; read-only weekly dependency audit workflow (stable direct packages); manually review updates grouped by risk with separate major/native-plugin commits. SDK-bound intl remains resolved from Flutter. Do not use dependency_overrides to force resolution.

## 2. Findings by severity (baseline line references)

| Severity | Evidence | Required fix |
|---|---|---|
| Blocker | lib/features/chats/presentation/providers/dm_audio_provider.dart:17–37, 174–199; lib/features/rooms/presentation/providers/live_voice_provider.dart:296–315, 328–351, 363–416; ios/Runner/AppDelegate.swift:216–234 | Room entry can overtake unawaited DM cancellation and AVAudioSession restoration. One serialized app policy, native completion acknowledgment, fail closed before any new media owner; test concurrent joins, permission dialogs, signout and cancellation. |
| Blocker | android/app/src/main/AndroidManifest.xml:1–38; ios/Runner/Info.plist:15–16 | No Android room FGS/lock controls; iOS audio mode exists but runtime evidence missing. Do not claim background continuity. |
| Blocker | lib/features/auth/data/native_auth.dart:52–120; lib/features/notifications/data/native_push.dart:132–150 | DPoP-bound login/refresh, native Firebase, account-switch and backend DM push PR #35 require configured staging and signed-device evidence. |
| Blocker | .github/workflows/flutter.yml:28–58; docs/PLATFORM_READINESS.md | No latest native build/installation; App Store user-generated-content reporting and moderation operations, 4.8 sign-in equivalence, store privacy/deletion declarations need owner validation. DM message reporting is present; user/room report coverage is not equivalent. |
| Major | lib/design_system/theme.dart:90–107, 229–300 | Fixed-duration custom motions remain; no medium baseline or Android Material You setting. Branded high contrast strengthens neutral/error roles but not all brand pairs. Preserve web normal palette, contrast-aware paired roles and explicit opt-in system palette. |
| Major | lib/design_system/theme.dart:302–350, 446–518 | Baseline used 2021 typography and unsupported component approximations. Official 1.14.0 supports opt-in text/FAB, typography and LoadingIndicator; do not replace every control. |
| Major | android/app/src/main/AndroidManifest.xml:35–38, ios/Runner/Runner.entitlements; lib/app/live_router.dart:39–120 | go_router paths and push destinations are not verified HTTPS App Links / Universal Links. Add only after hosted assetlinks.json/AASA and signing verification. |
| Major | lib/features/rooms/presentation/providers/live_voice_provider.dart:371–385, 912–947 | Reconnect stops confirmed mic; no single interruption/route/background state model. Never auto-enable mic after interruption, process death, route change or reconnect. |
| Major | lib/core/network/server_events.dart:12–67 | Existing native SSE decoder/transport handles framing, auth, Last-Event-ID and timeouts. Add max event/frame size, cancellation on lifecycle/signout and malformed UTF-8/partial chunk, retry/backoff contract tests; no extra SSE package. |
| Major | lib/design_system/widgets.dart:89–146 | Initials/photo fallback works; DiceBear identity parity and decoded image size budget unverified. Use existing HTTPS avatar from server or approved local asset; never send private name/email to a third party. No disk caching for private voice media. |
| Major | lib/features/rooms/presentation/widgets/room_comments.dart:678–679, 877, 1060; lib/features/chats/presentation/widgets/chat_bubble_frame.dart:51–52; lib/features/profile/presentation/widgets/profile_details_editor.dart:99–140 | Existing direct design literals remain; audit feature-by-feature, replace with Space/SadaShapes, custom semantic roles only for meaningful geometry. Transparent fill and zero identity are not palettes; protocol sizes/timeouts are domain limits. |
| Major | test/design_system_test.dart:96–218, test/create_room_test.dart:895–907 | Existing paired-color and guideline tests cover several screens; no all-route golden matrix, manual VoiceOver/TalkBack, Switch Control or performance benchmark evidence. |
| Minor | lib/design_system/theme.dart:294–300 | Deprecated background/onBackground/surfaceVariant compatibility roles intentionally mirrored; remove usages in features, then remove aliases only when legacy dependents gone. |
| Minor | ios/Runner/Info.plist:7–10 and Android resources | Native permission usage text needs localized InfoPlist.strings/native notification channel localization. |

## 3. Material 3 Expressive decision

Choose **Excellent**: grounded, readable hierarchy, expressive communication/learning accents and only three strong moments (room join, mic state, create room), not continuous decorative transform on every list entry. Maintain Ocean & Coral and same web layout hierarchy; platform chrome/interaction conventions win.

Verified actual 1.14.0 source: only OutlinedButton, FilledButton/FilledButton.tonal, ElevatedButton, TextButton, IconButton and FloatingActionButton theme classes have StyleVariant.material3Expressive. Selectable variants exist on Filled/Outlined/Elevated/Icon as supported by public constructors. LoadingIndicator (default/contained, determinate/indeterminate), Typography.material2025 and emphasized text, Springs standard/expressive spatial and effects tokens, MaterialShapes/MaterialShapeBorder are official APIs. No global expressive flag; don't claim full compliance for other widgets. m3.material.io spec pages required JavaScript in the retrieved environment: direct normative detail could not be fully read; use confirmed official package implementation + Google design rationale, and verify manual component specs before changing unsupported components.

| Component | Choice / behavior |
|---|---|
| Filled/tonal, outlined, elevated, text, icon, FAB | Official M3E variants, minimum 48 logical dp; official shape states; preserve custom canonical create-room capsule (not a FAB). |
| Button groups and split | Native SegmentedButton for selection; ButtonBar/Row + MenuAnchor for separate action/menu; custom grouped corners only when meaningful, touch/focus each action. No third-party group dependency. |
| App bars, nav bar/rail, chips, sliders, sheets, dialogs | Official M3 standard with semantic token styling; custom capsule/room toolbar only for parity. Android predictive back and iOS swipe-back not custom gestures; Cupertino adaptive confirmations/pickers where appropriate. |
| Loading/progress | Official LoadingIndicator only at meaningful short indeterminate waits, explicitly static status in reduce-motion (source does not expose a dedicated reduced-motion check). Standard Linear/CircularProgressIndicator for real progress, preserve inline compact spinners. |
| Room UI | Custom native composition: speaker grid, speaking outline + labeled state, mic explicit enabled/muted, host authority, hand-raise semantics, reaction controls, participants and connection status. Keep LiveVoice instance across width/nav, animate local glyph only. |

Candidate archives were downloaded from pub.dev and SHA256 verified. Counts of test files, semantics and motion references are static signals, not accessibility conformance or test results. All candidates are unofficial; none chosen.

| Candidate | Stable / UTC release / license | Platforms and dependency | Quality evidence and risk |
|---|---|---|---|
| material_3_expressive | 1.2.5 / Dec 14 / MIT | Both, material_ui ^1.13, cupertino_ui, motor, dynamic_color, material_new_shapes | 92 test files; explicit semantics and some reduced-motion code. Recent 1.x, broader M3E theme/component lock-in. Fallback candidate only if a verified essential component is missing. |
| m3ekit | 1.0.0 / Dec 15 / MIT | Both; only Flutter, imports deprecated material.dart | 4 test files, semantics/reduced-animation references; very new (5 days), type compatibility and maintenance risks. Reject. |
| material_expressive_ui | 5.2.2 / Dec 18 / BSD-3 | Both, independent ui_core and material_color_utilities instead of material_ui | 201 test files plus semantics and reduce-motion implementation. New broad Compose-style reimplementation, large lock-in even with 5.x numbering. Reject. |
| m3_expressive | 1.0.0 / Apr 17 / MIT | Both, legacy flutter/material.dart | 1 test file; no explicit semantics/reduce-motion references in inspected lib. Narrow but incompatible/less active. Reject. |
| m3e_core | 1.1.6 / Nov 28 / MIT | Android native plugin only; material_ui ^1.3, motor, vector/path helpers | 32 test files and explicit semantics; no direct reduction-of-motion references in inspected lib. iOS support not declared; reject. |

Fallback: official standard M3 variants and small feature-local composition. If future essential gap needs a community widget, isolate one adapter behind existing design-system contract and acceptance tests; no third-party ThemeData, navigation or state adoption. Exit = replace adapter with official component and compare semantic/golden behavior. Review coverage on every Flutter and material_ui stable release.

Theme plan: single scheme builder with web-pinned normal Ocean/Coral/Lavender, full paired roles and surfaces. Medium/high use contrast 0.5/1.0 and correct affected foreground/container pairs, not merely outlines. Optional Android 12+ dynamic wallpaper palette (system option, not brand replacement); use generated/harmonized accent pairs and contrast tests. Seed fallback on iOS/older Android; do not fake dynamic color. Fixed roles remain paired and semantic. Keep system Latin/Arabic default initially; Google Sans Flex is open-source variable family (Google Design), but Arabic expressive axis parity is still a gap (google/fonts#10442). Evaluate bundled OFL files with axis/subset verification, native Arabic shaping, diacritics, mixed text and bold metrics; Noto Sans Arabic or system fallback, no remote font dependency. Use official 2025 typography/emphasized roles and existing semantic size overrides; do not constrain TextScaler. Shape scale existing 4/8/12/16/28/32 and pill plus zero; contextual connected grouping and mic shape morph only on confirmation. Use Springs standard/expressive spatial/effects with AnimationController.animateWith(SpringSimulation(...)) when motion-relevant; short non-spatial fade can remain duration-based. Snap in reduced motion, keep label, respect TickerMode; measure vsync on actual devices. No animation of every live event.

## 4. Audio ownership and implementation sequence

LiveKit currently owns room WebRTC/AudioManager configuration; DM uses native AVAudioRecorder/AVAudioPlayer and MediaRecorder/MediaPlayer via sadafm/voice_notes; packages audio_session, just_audio and record are NOT direct dependencies. iOS one global AVAudioSession; Android playback requests transient AudioFocus and restores on completion, while LiveKit communication audio owns route/focus. Native DM cancels on inactivity/interruptions; Dart permission and lifecycle generation guards present. The policy is currently split between providers and stop is unawaited. Do not add parallel session controllers or generic background players.

App-wide policy owner: serialize transitions and reserve lease BEFORE native changes; LiveKit adapter configures OS only while room lease held, DM native adapter owns OS only during a voice note; no overlapping lease. Permission check can finish late, so use monotonic generation; stale completion releases its own handle only. Prior release must be acknowledged (with error/timeout as blocked, not best-effort success); don't join/create or acquire mic on failure. Track transport, capture, interruption, output route, foreground status as orthogonal properties, not a single enum that loses concurrent facts.

| Event | Next/requirements |
|---|---|
| explicit Join idle | reserve room lease, settle DM capture/playback, native ack, join server then LiveKit, listening muted |
| explicit unmute | permission and stage role, confirmed track, speaking; loss of permission or invalid intent mutes/disconnects |
| voice note record/play | only idle/no room lease, permission and focus; release on cancel, done, route loss, signout |
| call/alarm/focus loss | invalidate capture intent and mute; interruption status announced once; release DM; room transport may continue only if platform supports it; never auto-unmute |
| route change | confirm actual route, update output UI; headset removal while speaking mutes, reconsider speaker preference without force; don't treat a route change as new room |
| background | room listening only with user-visible compliant foreground service or verified iOS audio mode; speaking only if policy/explicit permission and service already foreground; otherwise mute; DM stops |
| network loss | reconnecting, stop captured mic; LiveKit owns reconnect, no competing retry; after fresh authorized snapshot return listening |
| process death/signout/leave | stop audio and service, revoke generation, release room session; no autojoin or microphone restoration |

Native design contract (to implement and compile together, not existing API): Pigeon @HostApi AudioHost.releaseVoiceNoteAudio(generation) -> acknowledged only after native release, setRoomForeground(generation, active, microphoneRequested) -> effective status; @FlutterApi AudioEvents.onInterruption(generation, began), onRouteChanged(generation, route), onRoomControl(generation, action). Kotlin: main/serialized ownership, AudioManager focus callback, AudioDeviceCallback, ACTION_AUDIO_BECOMING_NOISY, communicationDevice selection API >=31 (fallback LiveKit), service startForeground while visible, permission-gated microphone and mediaPlayback types, dedicated localized notification channel, Stop/Leave and Return controls; optional mute only after real safe channel acknowledgment. Use MediaSession if actual listening controls map to media session; do not masquerade room as Telecom phone call. Do not start foreground microphone service from push, reboot or background. Android 15 restricts audio focus to top app or running FGS. iOS: AVAudioSession.interruptionNotification, routeChangeNotification, mediaServicesWereResetNotification observe/coalesce on MainActor; route/output stays via LiveKit; UIBackgroundModes audio already present. MPNowPlayingInfoCenter/MPRemoteCommandCenter only after validating audio semantics and system control expectations; no VoIP push or CallKit for generic drop-in rooms. Explicit permission denial/retry/settings via existing permission_handler and native request; OS refusal cannot be overridden. No native audio code is considered complete until Kotlin/Xcode compiled and device-tested.

Suggested Pigeon dev-only 31.1.0 (2026-12-18, BSD-3, Kotlin Android/Swift iOS, established official generator; no user-facing UI). Generate both outputs from one schema in phase, review methods, same version across Dart/hosts; no hand-written generated code. The following proposed schema was actually generated in an isolated dev-only Pigeon 31.1.0 probe; it is **not added to shipping dependencies or registered with the app**. The generated Kotlin interface uses suspend functions, Swift uses async throws. The host implementations and actual OS behavior are still pending.

```dart
import 'package:pigeon/pigeon.dart';

enum AudioRoute { unknown, speaker, earpiece, wired, bluetooth }
enum RoomControl { returnToRoom, mute, leave }

@HostApi()
abstract class AudioHost {
  // Reply only after native DM recording and playback are released.
  @async
  void releaseVoiceNoteAudio(int generation);
  @async
  bool setRoomForeground(int generation, bool active, bool microphoneRequested);
}

@FlutterApi()
abstract class AudioEvents {
  void onInterruption(int generation, bool began);
  void onRouteChanged(int generation, AudioRoute route);
  void onRoomControl(int generation, RoomControl action);
}
```

Generator CLI checked against downloaded source:
```sh
dart run pigeon --input pigeons/audio.dart \
  --dart_out lib/core/audio/audio_messages.g.dart \
  --kotlin_out android/app/src/main/kotlin/com/sadafm/mobile/AudioMessages.g.kt \
  --kotlin_package com.sadafm.mobile \
  --swift_out ios/Runner/AudioMessages.g.swift
```
First test race: delay DM native stop acknowledgment, request join; assert no room API or LiveKit initialization until ack; denial/stale account abort. Then unit transition/lease tests, method-channel adapter fake, Kotlin service tests and Swift AVAudioSession adapter tests; physical tests for phone calls, alarms, external audio, Bluetooth/wired removal, lock/background, loss/reconnect, signout, kill/relaunch and notification controls.

## 5. Migration parity and decisions

| Web feature | Flutter equivalent | Status / risk |
|---|---|---|
| Auth0 | Native PKCE/system browser, credentialsManager, DPoP | Wired; high staged refresh/account-switch risk; no extra secure storage |
| Live audio/realtime | LiveKit 2.15 + server events | Wired; blocker device audio policy. Verify echo cancellation/noise suppression/AGC from actual track config and devices; no claim of web-specific enhanced filter |
| Notifications | FlutterFire FCM/APNs + SSE | Wired; blocker configuration, backend DM push PR #35, background delivery |
| SSE | http streamed response, existing typed domain providers | Wired; major cancellation/bounds/reconnect coverage; no duplicate transport |
| DM | native threads, native voice notes/GIF, read/invite | Wired; stage/service/device risk |
| Avatars | PersonAvatar HTTPS photo and initials | Partial; use canonical server-provided DiceBear if supported; no new external identity request |
| Flags/SVG | flag 7.1, transitive flutter_svg 2.6 | Implemented; preserve non-spoiling EN/FR/AR semantics |
| i18n | intl + generated ARB + standalone delegates | Implemented; native strings, 200%/RTL testing remain |
| Observability/analytics | no browser Faro in runtime | Gap. Prefer Firebase Crashlytics for crash diagnostics using existing configured Firebase; Grafana backend telemetry continues. No user content, auth token, mic recordings, session replay, contact IDs or chat URL query; collection opt-in per policy. Add aggregate performance only after product/privacy agreement. |
| SEO/SSR/cookies/localStorage/hover/context click | Native adaptive surfaces, scoped prefs and secure auth | intentionally not ported; no web UI; system auth browser allowed. |

| Additional dependency | Candidate (exact and date; license; native support) | Recommendation and accessibility |
|---|---|---|
| System dynamic palette | dynamic_color 2.1.0 (Aug 20, Apache-2, Android yes/iOS no) | Official Material publisher; guard Android only and fallback for iOS. No UI. No new package until contrast/prefs phase. |
| SVG | flutter_svg 2.6.0 (Dec 11, MIT, both) | Official Flutter maintained; already transitively locked; only direct if new SvgPicture use; semantic label/exclude decorative. |
| Image cache | cached_network_image 4.1.2 (Dec 16, MIT, both) | Established, recent major; in-memory ImageProvider sufficient initially, only public avatar disk cache if profiling warrants with eviction/size limits. Placeholder and label app-owned. |
| Crash | firebase_crashlytics 6.2.0 (Dec 14, BSD-3, both) vs sentry_flutter 10.9.0 (Dec 18, MIT, both) | Prefer Crashlytics (existing Firebase, no second vendor); mature, recent builds. Sentry offers native crashes/tracing but requires SwiftPM and larger telemetry policy. No onscreen UI, no extra data until approved. |
| Pigeon | 31.1.0 (Dec 18, BSD-3, both codegen targets) | Add dev only for typed audio surface, no app UI. |
| Mocktail | 1.0.5 (Apr 10, MIT, Dart test both) | Existing hand-written fakes are sufficient; consider dev-only if it actually reduces focused fake boilerplate. |
| Permissions | permission_handler 13.1.1 | Already retained; official OS dialog, retry/settings. |
| SSE / noise / background audio | existing http / LiveKit / native bridge | No extra package for redundant transport, player/session APIs or unsupported enhanced noise filtering. |

## 6. Phases, effort and acceptance

Estimates are engineering days excluding obtaining credentials/devices/store review and unanticipated native build blockers. Each independently reviewable and must not weaken existing tests.
- A: stable two-step package migration and official theme opt-ins (0.5–1 day). SDK/locked versions, formatter/analyzer/all tests; Android and iOS exact head builds.
- B: audio exclusive handoff and policy state, foreground listening/service + lock screen, OS interrupt/route/lifecycle integration (4–7 days). Native device matrix and stage permissions; complete before claiming reliable rooms.
- C: full tokens/contrast/system appearance, spring motion and high-scale adaptive shared controls (2–4 days). Contrast pairs >=4.5 text, >=3 meaningful boundary; 48 dp target both platforms (iOS floor 44 pt), fixture/goldens and native screen readers.
- D: feature-by-feature audio room/discovery first then create/picker, comments/games, chats, people, alerts, profile/settings/onboarding (4–6 days). Preserve all server actions; RTL/LTR light/dark medium/high, 100/200% text, landscape, hinge, insets, accessibility.
- E: HTTPS link associations, configured auth/push, privacy, crash diagnostics, user/room reporting, data-deletion, store readiness (3–5 days plus contract/ops). Server PR #35 separately linked; no merger/deploy.
- F: profile and device qualification (2–3 days). Mid-range cold process launch under 2s measured time-to-interactive using profile/release; 60/120 Hz frame budget 16.67/8.33ms; Flutter DevTools Timeline UI/raster p95/p99 and long-session heap after GC; audio dropout/reconnect and power ratio against same room baseline. No measured claim today. Android API 26 and 31+/36/37, 320 dp and large Pixel, tablet/fold/landscape; iOS minimum supported, current/previous on small and large iPhone and iPad. Signed exact-head build and distribution only with approval.

Accessibility: existing guideline tests (rooms discovery, create room, room comments) plus every major screen with tester.ensureSemantics and androidTapTargetGuideline, iOSTapTargetGuideline, labeledTapTargetGuideline, textContrastGuideline. Goldens with bundled/verified test fonts, 320/390/840 width, light/dark/high/medium contrast + 200% text Arabic and LTR. Use labels in ARB, Semantics selected/toggled/value, non-color icon+label, meaningful live regions only for connection/permission changes, no broadcast every audio level/reaction/timer, logical traversal and swipes with visible/menu alternatives or custom semantic actions. Native manual script on both: sign in; navigate Rooms and select card; join muted; focus state/participant order; request mic and deny (settings recovery), grant and speak; mute; navigate away/return; call interrupt and headset disconnect verify no auto-unmute; leave; open authorized DM, record/play/cancel, tap Send, read results. Repeat with Switch Control/Voice Control/access, keyboard focus, RTL, bold/magnified text, reduce motion/transparency and contrast; record platform, OS, commit, pass/failure, not inferred from widget test. No clipping at true OS maximum.

Platform trade-offs: Android predictive back/edge-to-edge, native photo picker and notification channel; iOS native swipe-back and system action/share sheets, picker/permission prompt, platform scroll/haptics, no faux Liquid Glass. iOS dynamic wallpaper not supported. Deep links go_router + verified domain association/signing; never restore audio capture from process death. FCM refresh/account reconciliation remains backend-authoritative. Keep standard TLS/DPoP; no blanket certificate pinning (CDN rotation/outage risk; evaluate managed pinning only with backup/rotation plan). No API keys that authenticate server operations in bundle; public app IDs okay. Store inventory of effective manifest/third-party privacy, privacy manifest required reason APIs, permission usage strings, Play data safety/deletion and moderation; Apple guideline 4.8 qualifying equivalent sign-in and 1.2 moderation verified operationally, not just a report button.

## Decision log

| Decision | Options | Reason |
|---|---|---|
| Excellent expression tier | foundational/excellent/transformational | prioritize joins, mic, primary create action; rest calm with touch-first native widgets |
| Official M3E | official/community/custom | actual 1.14 supplies key components/type/motion; fallback M3/custom domain composition, avoid forks |
| Native audio policy | multiple plugin-owned/global policy | serialize one lease with adapter owning OS only when allowed; no redundant audio player stack |
| Keep brand default | force device color/brand + optional system | consistent web identity with accessible opt-in dynamic on Android; iOS seeded fallback |
| System fonts initially | Google Sans Flex everywhere/system/bundled subset | Arabic axis/support and 200% verification before asset change |
| Existing SSE and auth | introduce packages/reuse | existing contracts tested locally, native credential manager and DPoP, no redundant stack |
| Crash diagnostics | Crashlytics/Sentry/none | choose existing Firebase vendor, gated privacy/config; no automatic new dependency |
| Preserve token push | FID migration now/later | backend contract is token; no silently broken delivery |
| Native build gate | infer from fixture/build exact head | exact signed device behavior mandatory; CI failure not a source test failure |
| Release policy | merge now/draft staged verification | 0/130 staging verified; no deployment or store claim |

References: https://m3.material.io/ ; https://design.google/library/expressive-material-design-google-research ; https://design.google/library/google-sans-flex-font ; https://github.com/google/fonts/issues/10442 ; https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui ; https://docs.flutter.dev/release/breaking-changes/android-build-tool-minimum-versions ; https://pub.dev/packages/material_ui/changelog ; https://pub.dev/packages/cupertino_ui/changelog ; https://pub.dev/packages/go_router/changelog ; https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-app-developers ; https://developer.android.com/develop/background-work/services/fgs/service-types ; https://developer.android.com/media/optimize/audio-focus ; https://developer.apple.com/documentation/avfaudio/avaudiosession ; https://docs.flutter.dev/ui/accessibility/accessibility-testing ; https://developer.apple.com/app-store/review/guidelines/ ; each dependency's pub.dev package metadata and changelog.

## 7. Executed verification for upgrade slice

- Router-only: 362/362 tests; zero analyzer issues. Material upgrade plus official typography/text/FAB opt-ins: 16/16 focused design tests, final verify.sh 362/362 tests, zero analyzer issues, locked resolution/l10n/format/boundaries passed. Six offline Flutter visual fixtures inspected at English light 390, Arabic dark 320/200% and French light 840 widths. No actual device visual evidence.
- Pigeon 31.1.0 isolated schema generation passed for all three languages; generated Kotlin interface source compilation passed. No shipping native audio integration or iOS compilation.
- Gradle 9.5 distribution checksum and wrapper launch passed, but Gradle configuration fails resolving Flutter SDK Kotlin DSL plugin 6.5.7 from Gradle Plugin Portal. APK packaging unverified; Xcode unavailable. CI previous failure still needs runner recovery. Staging gate 0/130 remains unchanged. Do not advance the release gate or claim store readiness.

## 2026-12-20 follow-up — native audio handoff, expressive controls and safety hardening

The earlier findings describe the baseline, not the exact latest source. This slice closes the client-side race and initial foreground-listening service implementation; it does not certify a production audio release.

| Finding | Implementation / evidence | Remaining risk |
|---|---|---|
| DM audio could race room entry and account teardown | `core/platform/room_audio_gate.dart`, `LiveVoice._prepareAudio/_releaseOwnedAudio`, Kotlin/Swift `releaseForRoom`; acknowledged native release before any join/create request and shared lease held until teardown. Regression tests cover denied handoff, disposed account, overlapping owners and foreground start/stop ordering. | Physical AVAudioSession, headset and WebRTC behavior. Failed teardown intentionally blocks reuse until app restart. |
| Unmute could survive a reconnect while the server request was outstanding | Track in-flight unmute and invalidate intent on reconnect, permission change and host mute. Terminal disconnect releases media/service; explicit mic action required again. App pause mutes capture and reconciles server state. | Native interruption/route event delivery, audio focus/route switching and server acknowledgement on actual devices. |
| Android background playback | Non-exported `RoomPlaybackService`, mediaPlayback FGS type, private localized ongoing notification with return-to-app tap; service promotion and stop acknowledged. No auto-restart on process death, no microphone or phoneCall service type. | Device verification of Android 12+/15+ restrictions, notification denial, task removal, screen lock and background audio. Dedicated lock-screen leave controls/MediaSession and iOS remote controls are not implemented; no claim of background speaking. |
| High contrast and shape | Standard web identity unchanged; separate medium/high seed-generated foregrounds and fixed roles, retained brand selection containers with contrast-adjusted ink, six theme baselines exercised by contrast test. Room participation control uses official `Springs.expressiveDefaultSpatial` and snaps when either reduced-motion signal is active. Replaced common direct spacing and radius literals with `Space` and `SadaRadii` across features without changing geometry. | Medium baseline is implemented/tested but not exposed as a separate settings preference. Android system wallpaper colors, remaining component-specific geometry/typography literals and full golden/device matrix remain. |
| SSE memory and parsing | Bounded 256 KiB line/1 MiB event data, strict UTF-8, initial BOM, split CRLF/Unicode, inherited cursor and incomplete event behavior; focused tests cover malformed and over-limit data. | Server/staging event-size compatibility, long-running device profiling. No new transport dependency. |
| iOS required reasons and localized system prompts | English/French/Arabic `InfoPlist.strings`, app privacy manifest for private UserDefaults (CA92.1) and metadata of temporary voice-note files (C617.1), Xcode build resource membership. | Actual archived app privacy report, third-party manifests, App Store collection declarations and Xcode build. This is not a complete data-collection declaration. |

Decision log:
- One shared room lease with native acknowledged release rather than a second audio engine or global session plugin. Existing private channel is sufficient for the small handoff; typed Pigeon remains a proposed follow-up requiring dependency approval. No changes to backend contracts.
- Background audio is listening-only on both OSes until microphone/interruptions are validated; limited Android notification opens the existing app rather than masquerading as media/Telecom controls. This is a deliberate privacy/platform-convention trade-off, not full background speaking parity.
- Contrast baselines preserve standard Ocean & Coral web identity. For elevated contrast, pinned selection containers avoid generated neighboring tones collapsing against filled actions; content pairs and meaningful boundaries remain tested. No unverified wallpaper palette, custom font, or community theme package.
- The primary room-control spring is applied only to confirmed state, not every participant audio frame. Its touch target remains stationary and motion is suppressed for system reduced-motion settings.
- No new runtime dependency or collection of production analytics/crash reports was added pending explicit approval. Continue with dynamic_color/Pigeon/Crashlytics only after approval and the stated privacy/configuration gates.
- No merge, deployment, signed-device testing or staging gate advancement; the user-service companion draft PR remains a separate dependency.

References: Android [foreground service types](https://developer.android.com/develop/background-work/services/fgs/service-types), [service launch](https://developer.android.com/develop/background-work/services/fgs/launch), [audio focus](https://developer.android.com/media/optimize/audio-focus); Apple [required reason APIs](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api) and [approved reasons](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitypereasons). All platform calls were checked against the installed SDK or documented API.
