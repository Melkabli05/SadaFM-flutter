# Android and iOS readiness audit

Audit date: 2026-12-14; navigation description reconciled with the production route on 2026-12-19. This is a source and local-tool audit, not a store-compliance or production-readiness claim.

## Shared design and navigation

- The app remains one Flutter project with feature-first screens, Riverpod state and `go_router` navigation. Room, people, settings and server state are not duplicated by platform.
- The production Android/iOS shell shares `SadaExpressiveNavigation`: a floating capsule and separate Create Room action, with labelled destinations when the capsule cannot fit at the current width or text scale. The destinations keep the existing indexed branch stacks. Widths of 700 dp and above use the existing `NavigationRail`. Keyboard insets temporarily hide the compact tabs.
- `SadaWindowMode` uses compact below 600 dp, medium from 600–839 dp and expanded at 840 dp. Expanded active rooms place stage/activity beside comments while sharing the same app-scoped `LiveVoice`; the fixed composer and room-scoped expandable sections keep their state when the window changes. Other thresholds are 360 dp (extra-compact padding), 600 dp (discovery columns), 700 dp (navigation rail) and 840 dp (content cap). The single-pane app shell uses Flutter's `DisplayFeatureSubScreen` to keep route content on the logical-start foldable pane and clears the hinge from descendant layout constraints.
- Confirmation prompts use `showAdaptiveDialog` and `AlertDialog.adaptive`. Account deletion, ending a live room, blocking a member, stopping an activity and deleting a room comment use the platform's destructive action styling.
- Discovery switches to two columns at 600 dp of available content width. Narrow windows keep a single list. Both layouts call the same room-entry action and render the same service data.
- The root router uses `StatefulShellRoute.indexedStack`. `MaterialApp.router`, both GoRouter instances, the shell pages and each navigation branch now have restoration IDs. Flutter restart-and-restore widget tests confirm the selected tab, room-discovery query and scroll position, and People search text and scroll position are recovered; People search is reissued after restoration. The production account profile editor restores its open bottom-sheet draft, including text and conversation preferences. Other forms and OS process-termination tests on Android/iOS remain outstanding. The live router owns its voice provider outside nested destinations and reconciles the server snapshot on app resume. No `WillPopScope` or custom back-gesture handler was found; native GoRouter/Flutter route defaults remain in use.
- App themes supply light, dark and high-contrast variants, English/French/Arabic localizations, directional layout, Android `disableAnimations` and iOS `reduceMotion` handling, and 48 dp Material button targets. The full `TextScaler` is preserved; discovery's compact composition uses a 24 sp metric to account for nonlinear scaling. Flutter Accessibility Guideline tests exercise tap-target size, labels and text contrast in Arabic high-contrast large-text discovery and the active-room composer. These source and widget-test results do not replace VoiceOver/TalkBack or physical large-text device testing.

## Android project state

- The app source manifest declares LiveKit's network, microphone, audio-routing and Bluetooth permissions. The app asks for Android 12+ Bluetooth connect permission only when the user joins a room; it does not request Bluetooth scanning or advertising. The Android debug APK builds with `compileSdk` 37 for `permission_handler_android`; the merged manifest confirms `targetSdk` 36 and `minSdk` 26. It includes the contextual Bluetooth connect permission. The API 35 emulator ran the preview build at normal size and at 320 dp/200% text for screenshots. The Pixel 8a native account integration test did not complete; its test fixture stalled around profile language selection, so this is not physical-device journey evidence. The existing `flutter_webrtc` Kotlin Gradle Plugin warning remains.
- The app declares a listening-only mediaPlayback foreground service and its required permissions, not a microphone foreground service. It also declares `POST_NOTIFICATIONS` and disables Firebase messaging auto-init and analytics collection. FlutterFire adds its FCM receiver/service through manifest merging. The permission request is explicit in Settings, not on login. The current merged APK manifest and actual delivery have not been verified.
- On Android 15 and later, edge-to-edge is enforced when the app targets API 35 or newer. The Flutter screens use `Scaffold`, safe areas and keyboard resizing, but system-bar contrast, cutouts, gesture navigation and three-button navigation still require device verification against the release APK.
- A later USB check on 2026-12-14 found the Pixel 8a on Android 17/API 37. The configured debug APK was installed and launched; the capture confirms the sign-in entry screen only. Auth0 login, backend requests, LiveKit/audio behavior, system-bar contrast and navigation-mode checks were not run. Earlier device-list checks in this session showed only macOS and Chrome, so physical-device availability changed during the session.

## iOS project state

- The Xcode project sets an iOS 15.0 deployment target and allows portrait and landscape orientations. `Info.plist` declares microphone and photo-library usage descriptions and the `audio` background mode.
- The iOS `AppDelegate` installs the timezone and foreground DM voice-note method channels. DM audio uses native AVAudioRecorder/AVAudioPlayer and observes application inactivity and AVAudioSession interruptions; room audio remains owned by LiveKit Flutter 2.15.0. The iOS microphone purpose string includes recording a voice note. English, French and Arabic permission descriptions and an app-owned required-reason privacy manifest are registered in the Xcode resources. No new audio dependency or background capture mode has been introduced. iOS compilation and native audio behavior remain unverified.
- The current Mac has only Command Line Tools selected (`xcode-select -p` returned `/Library/Developer/CommandLineTools`). `xcodebuild` and `simctl` are unavailable, and Flutter does not see an iPhone. iOS build, simulator, VoiceOver, audio-interruption and physical-device behavior are therefore unverified.

## Device-local inbox preferences

- Flutter stores chat pin IDs under the authenticated account subject through the private `sadafm/dm_pins` platform channel. Android uses private SharedPreferences; iOS uses UserDefaults. Neither writes messages, sends service requests, nor synchronizes pins across devices. The method-channel behavior and account isolation are tested with a controlled platform response. Kotlin source compilation passed; actual persistence across OS process death and native iOS compilation still require device verification.

Quiz rotation uses a separate private platform channel and native SharedPreferences/UserDefaults keyed by the authenticated subject and quiz pack. It stores only used public question IDs and the last confirmed run. No new backend calls, answer data or cross-device sync; unavailable storage falls back to an in-memory preview. Physical OS process-death persistence and iOS compilation still require verification.

## Audio and permission boundaries

- The room session survives navigation; joining is muted and microphone activation remains explicit and permission-aware. Do not auto-unmute after resume, reconnect or route changes.
- iOS declares background audio, but background listening, background microphone capture, audio focus/interruption behavior, lock-screen behavior and Bluetooth/wired route changes have not been verified on an iPhone.
- Android requests the microphone only for speaking or explicitly recording a DM voice note. The app starts an Android mediaPlayback foreground service only from the user-initiated join/create flow, awaits its promotion, and stops it on failed entry, terminal disconnect, leave, or teardown. The private ongoing notification opens SadaFM; it does not pretend to implement a media session or a phone call. Explicit foreground-only capture policy mutes on app pause on both platforms; background microphone capture is not supported. Native listening continuity and service lifetime remain device-test gates.
- Both app entrypoints call `LiveKitClient.initialize()` before rendering, as required by the SDK setup guide.
- The active room exposes an explicit speaker/phone-earpiece preference through LiveKit's `AudioManager` and never forces speaker mode. If Android Bluetooth permission is denied, the room still connects muted and uses phone audio; a retry action and app-settings recovery are shown. Physical wired/Bluetooth routing, interruption recovery and headset connect/disconnect remain unverified on devices.
- Restoring a room route does not restore the app-scoped LiveKit connection or microphone state. The room still requires its Join action; the server issues and validates any new membership and media token.

- Native DM capture/playback uses the built-in Android MediaRecorder/MediaPlayer and iOS AVAudioRecorder/AVAudioPlayer. The user explicitly requests microphone access in the recording sheet; iOS uses its native permission request. Only one foreground recording/playback is allowed and it stops on background, sign-out or active room entry. The shared RoomAudioGate reserves ownership across account provider replacements; room entry awaits native release and teardown awaits native media and Android service stop. Failed teardown retains the lease rather than risking overlapping audio. Temporary capture files are removed; signed storage traffic uses a separate unauthenticated HTTPS client. Cross-client Ogg/Opus playback on older iOS, physical microphone permission, focus, interruptions, and audio quality have not been verified. The standalone Android bridge compilation is not a complete APK build.

## Native push client and outstanding prerequisites

- The owner confirmed Firebase Android and iOS app registrations for `com.sadafm.mobile` and approved the maintained FlutterFire dependencies. `firebase_core` 5.3.0 and `firebase_messaging` 17.2.0 are locked. Actual public build options are still needed from the intended environment. Android generates Firebase initialization resources from Dart defines; iOS generates the bundle plist during the Xcode build and declares a signing-profile-dependent APNs entitlement. No service-account, APNs private key or app configuration is committed. Verify signing and native startup on devices.
- The audited user-service registration contract is `POST /api/v1/notifications/push-subscriptions` with `token` and `platform`, and `DELETE` with the token. The client has explicit opt-in, OS permission recovery, account-scoped persisted consent, token rotation/reconciliation, retry and logout revocation/invalidation. Foreground SSE remains authoritative. Normal push taps open the authenticated inbox; account-scoped DM taps require a matching UUID. FlutterFire 17.2 deprecates (but supports) its token API in favor of FID registration; the server currently sends via the token field, so the FID API is deliberately not enabled.
- At user-service revision `e9823bcc`, `FcmPushServiceImpl` builds ordinary notification payloads, but messaging notices are data-only and configure Webpush headers only. A companion [user-service draft PR #35](https://github.com/Melkabli05/SadaFM-user-service/pull/35) now proposes native platform-specific visible notification payloads, with no sender/preview in native data and unchanged web behavior. Its focused extracted-payload JVM probe passed; full Micronaut tests remain unverified. Before release, verify Android and iOS foreground, background, terminated and account-switch delivery on configured devices. No native delivery claim is made.

## Store and backend gates

- Member blocking exists in the app and service contract. The source audit found no user/content report action and no report operation in the supplied API inventory. Room moderation controls are not a substitute for user reports, response operations and an abuse policy.
- Flutter links the published [Privacy Policy](https://sadafm.com/privacy) before sign-in and from Settings, and links [About SadaFM](https://sadafm.com/about) in Settings. The policy lists the privacy email and external account-deletion instructions; those public pages returned HTTP 200 on 2026-12-19. In-app deletion still needs staging verification. The privacy mailbox and deletion workflow, separate community/support resources, and store declarations were not verified by this client work.
- The app currently offers Auth0 authentication with Google and username/password connections. Before App Store submission, review the exact flow against guideline 4.8 and decide whether Sign in with Apple or another qualifying equivalent option is required.
- Age rating, child-safety scope, moderation staffing and response times, privacy disclosures, Apple privacy details, Google Play Data safety/deletion declarations, third-party SDK disclosures and store listing URLs are operational/store-owner work and are not verifiable from this Flutter repository.
- The live notification feature remains SSE while the app is running. Native push registration and safe tap routing are client-wired, not evidence of delivery on signed devices.

## Required follow-up evidence

1. Build the Android release target and inspect its merged manifest and effective target SDK; verify edge-to-edge and insets in gesture and three-button navigation on a Pixel and a tablet/foldable window.
2. Install full Xcode, build the iOS app, and test compact/expanded layouts, swipe-back, safe areas, large text, RTL, VoiceOver, reduced motion/transparency and dark/high-contrast appearance on a simulator and physical iPhone.
3. On Android and iOS, enable TalkBack/VoiceOver and platform font scaling at 200%; test focus order, room controls, fold/split behavior, keyboard insets, orientation changes, high contrast and reduced motion on physical devices. Widget guideline checks are not a certification.
4. Verify LiveKit audio on both platforms: background listening, screen lock, explicit microphone permission, call/assistant interruptions, audio focus, wired/Bluetooth connect/disconnect, network changes, resume and server reconciliation.
5. Obtain real report/moderation contracts and operational ownership; publish support, privacy, community-guideline and external deletion resources; complete store declarations and sign-in policy review before release.

## Official references

- [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/)
- [Apple Liquid Glass adoption](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)
- [Android mobile design](https://developer.android.com/design/ui/mobile)
- [Android edge-to-edge](https://developer.android.com/develop/ui/views/layout/edge-to-edge)
- [Android window size classes](https://developer.android.com/develop/adaptive-apps/guides/use-window-size-classes)
- [Flutter adaptive and responsive design](https://docs.flutter.dev/ui/adaptive-responsive)
- [Flutter platform adaptations](https://docs.flutter.dev/ui/adaptive-responsive/platform-adaptations)
- [Flutter accessibility](https://docs.flutter.dev/ui/accessibility)
- [Flutter state restoration on Android](https://docs.flutter.dev/platform-integration/android/restore-state-android)
- [go_router state restoration](https://pub.dev/documentation/go_router/latest/topics/State%20restoration-topic.html) (the implementation is checked against locked go_router 18.2.1 and its included restoration example)
- [LiveKit Flutter SDK](https://docs.livekit.io/transport/sdk-platforms/flutter/)
- [Apple App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- [Google Play account-deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111)
