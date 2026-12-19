# SadaFM mobile implementation status

The default Android and iOS targets are the native Flutter app. The earlier v0.4–v0.6 demo notes have been superseded by the dated implementation records below. The app retains the feature-first architecture, Riverpod, go_router, and the existing Codex harness.

## Current implementation

- Native Auth0 session flow and account onboarding; server-backed profile editing, language matrix, avatar, connections, privacy/preferences and account deletion.
- Profiles also store and display server interests, learning goals and weekly availability. Native Android/iOS timezone lookup supplies IANA zones, and people/profile views explain matches with localized server reason codes without presenting the score.
- Authenticated room discovery, an initialized app-scoped LiveKit session, user-controlled speaker/earpiece preference, contextual Android Bluetooth permission and recovery, stage and audience management, room chat and moderation, activities, Micro-Mic, achievements, presence and notifications.
- English, French and Arabic interface localization; room exchange languages include the supported sixteen-language selection list. Room participant rows use server-provided native-language context.
- The user and live-communication service contracts are checked against local revisions `30ec68f` and `381da7f` respectively. Calls have not been verified against deployed staging.
- Private messaging is not wired into the production mobile router. The December 19 source audit found a current authenticated DM controller in the user service (see follow-up below); it has not been integrated or verified on staging. Native remote notification delivery is not integrated because this repository has no Firebase Android/iOS app configuration or FCM client dependency.

## 2026-12-19 cross-client feature and redesign audit

Compared the web `design/expressive-state-cues` feature directories and the Flutter production route tree; the native UI covers sign-in/onboarding, Rooms, People, Alerts, Profile, Settings, and Achievements. It also exposes voice-room stage, audience, comments, activities and moderation via the same room session. The production route tree intentionally excludes the demo chat routes. The existing inventory is 96/102 client-wired, six unintegrated and zero staging-verified; it predates the latest messaging changes and is not a count of every current backend API.

- **Private messaging:** The web branch includes `chats` and `dm`. Current user-service commit [`e9823bc`](https://github.com/Melkabli05/SadaFM-user-service/commit/e9823bccd9c19c58c105d3eb053f47287b85a150) contains [`DmController.java`](https://github.com/Melkabli05/SadaFM-user-service/blob/e9823bccd9c19c58c105d3eb053f47287b85a150/src/main/java/com/sadafm/userservice/dm/web/DmController.java) under authenticated `/api/v1/dm`. Its REST surface includes conversation list/detail and requests, message history/send/edit/delete, reactions, report, changes, unread/read, mute/archive, typing and voice-note grants. Its DTOs include reply and room-invitation representation. This is source evidence that a new contract audit is possible, not evidence of mobile support or deployed behavior. Mobile integration needs a separately approved, tested phase; do not connect the demo routes or guess the realtime, invitation, auth, storage, or DTO contracts.
- **Native push notifications:** The inbox uses SSE. Native FCM/APNs registration and delivery remain missing, including the two push-subscription inventory routes. This requires platform configuration and device verification.
- **Room comments:** The joined snapshot supports current text, reactions, topic/pin and moderation; a dedicated history call, correction/GIF authoring and any new web-only comment modes need verified contracts and implementation.
- **Other inventory gaps:** Profile batch and standalone social counts duplicate data supplied to current mobile journeys; separately authored Two Truths statements are not needed by its current start request. Keep these routes unintegrated until there is a real caller.
- **Platform and release:** No Android or iOS device/emulator is exposed in this environment (Flutter enumerates Linux only). Background audio/interruptions, Bluetooth, native sign-in, notification delivery, screen readers, and staged service permissions are still release gates. No production credentials were used.

The design pass aligns the current supported feature surfaces and uses native interaction patterns; it does not establish full feature parity or a production-ready release. New web functionality and backend operations must be audited rather than silently simulated.

## Latest verification

Most recent on 2026-12-14, `./scripts/verify.sh` passed import and feature-boundary checks across 170 Dart files, formatting across 171 files (zero changes), analysis with no findings, and all 154 unit/widget tests. Rooms coverage checks the language-scoped 100-room first-page request, filter and scroll restoration, direct join, unavailable-room recovery, reversible card actions, responsive columns, retry and Arabic RTL at 1.7× text. A separate `room_switch_test.dart` case confirms an ended room link does not start a join attempt.

Captured the current production `SadaApp` shell and `LiveDiscoveryScreen` on the Android API 35 AVD at 1080×2400 and density 420 with local room/profile/service fixtures: [Rooms discovery screenshot](../harness/screenshots/rooms-discovery-direct-join-api35-fixture.png). Its temporary fixture entrypoint and APK were removed from the source; this is a visual layout capture, not server, Auth0, LiveKit audio or physical-device evidence. The connected Pixel 8a is still at the sign-in gate after Auth0 returned `access_denied`; this confirms only that the configured entry screen launches. The active-room screenshot below predates the current discovery work. The host lacks `simctl` and full Xcode, so iOS build and simulator rendering were unavailable.

`python3 scripts/check_release.py` remains fail-closed at 0/102 staging-verified operations; six inventory routes remain unintegrated. The API inventory and emulator/widget responses are not staging evidence. Prior Android account integration results and earlier limitations remain in the dated records below.

The API inventory lists 96 of 102 operations as client-wired. Six remain unintegrated: optional batch-profile lookup, profile social-count lookup, comment-history lookup, Two Truths statement submission, and FCM token registration/removal. Existing profile/list/snapshot/start responses cover the first four current mobile journeys. The release audit correctly remains fail-closed at 0/102 staging-verified; it has no deployed service and Auth0 evidence. Tests and emulator traffic use controlled responses and do not count as staging proof.

The dated entries below preserve the implementation and verification evidence for each completed slice. Keep them current when code changes; do not describe mock tests, local service inspection, or emulator control-service runs as deployed verification.

## 2026-12-12 profile matching details

The callback-driven profile editor now progressively expands interests, learning goals and an editable weekly availability grid. Quick presets reduce schedule setup; selection limits match the user-service contract. The native Android/iOS bridge reads the device's IANA timezone only when availability needs it, with a bounded timeout and retry state. Profile detail lists and the viewer-specific match reasons render in account, public profile and people views. Match scores remain server-owned and are not displayed.

Audited `UpdateProfileRequest`, `UserProfileResponse`, `DiscoveredUserResponse`, `ProfileDetailsServiceImpl` and `MatchScorer` against user-service revision `30ec68f`. `test/profile_details_test.dart` verifies optional DTO parsing, replacement and clear semantics, localized reason rendering without score display, selection caps, timezone submission, and a 320 px Arabic RTL editor with dark theme and 1.5× text. `./scripts/verify.sh` passed structure checks across 139 Dart files, formatting for 140 files, static analysis and all 99 unit/widget tests. `flutter build apk --no-pub --debug` succeeded with the existing `flutter_webrtc` Kotlin Gradle Plugin warning. Flutter detected only macOS and Chrome; no physical iPhone, Pixel or emulator was available. iOS build and simulator checks were unavailable because full Xcode and `simctl` are not installed. `python3 scripts/check_release.py` remains fail-closed at 0/102 staging-verified; six inventory routes remain unintegrated and no deployed services/Auth0 evidence were available.

## 2026-12-11 native application follow-up

The default Android and iOS app entry now uses native Auth0 configuration, the live account and room services, room discovery, an app-scoped LiveKit session, stage actions, activities, comments, alerts, relationships and achievements. Onboarding and profile selection cover sixteen common exchange languages. Account preferences use the server for theme, interface language, invitation access, online visibility and notification preferences. Notification taps route to the referenced profile or room. Native microphone capture starts muted and tracks server permission, host mute, capture denial and reconnection.

./scripts/verify.sh passed source boundary checks, Dart formatting for 100 files, static analysis and 37 unit/widget tests. This includes the native room reaction picker, event filtering, host-only chat moderation controls and a confirmed comment removal flow. The controlled native account integration passed on an Android API 35 ARM64 emulator. The Android debug APK builds with the native SadaFM brand assets.

The client coverage inventory currently lists 70 of 102 HTTP operations as wired with source evidence. scripts/check_release.py correctly reports 0/102 verified against staging. No live service or Auth0 tenant has been exercised. Full Xcode and connected physical iOS and Android devices were unavailable. Private messaging and remote notification delivery still lack a mobile integration contract and runtime evidence.

## 2026-12-11 native profile photos

Owner profile photos now use the native gallery picker and the user service's authenticated raw JPEG/PNG upload. Versioned public photos render in profiles, people lists, discovery, blocked members and room participants. Picker bytes determine their actual image type, including iPhone photos converted from HEIC, and uploads stay within the service's 5 MB limit. A failed upload reconciles the owner profile before reporting failure.

`./scripts/verify.sh` passed structure checks, Dart formatting, static analysis and all 44 unit/widget tests. The controlled native account journey passed on the Android API 35 ARM64 emulator, and `flutter build apk --no-pub --debug` succeeded. The local user-service controller and DTO contract was checked at revision `efa952b`. The client-wired inventory is 72/102; the release audit remains 0/102 verified against staging. The emulator test does not exercise photo picking, no physical iPhone or Pixel is connected, full Xcode is unavailable, and no deployed service or Auth0 tenant was used.

## 2026-12-11 profile language matrix

Owner and public profiles now read the authoritative language matrix with proficiency levels. Owners can add a learning language, update its level, and remove it; the server protects the primary native language. Loading, retry and empty states are present, language edits reconcile with the server, and level labels are localized in English, French and Arabic.

`./scripts/verify.sh` passed structure checks, formatting, static analysis and all 47 unit/widget tests. The account widget journey covers adding German, changing it to fluent, then removing it through controlled user-service responses. A retry test verifies recovery from a failed public matrix read. The Android API 35 native account onboarding integration passed, and the debug APK rebuilt successfully. Owner and public language routes were checked against user-service revision `efa952b`. The client-wired inventory is 75/102; the release audit remains 0/102 against staging. No deployed service or physical device language edit was exercised.

## 2026-12-11 confirmed account deletion

Account settings now offers permanent account deletion behind an explicit confirmation. Deletion is disabled while a room is active or connecting. The app calls the user service, reconciles a lost DELETE response with the owner profile read, then signs out. Confirmation explains the related data removal and server-configured best-effort Auth0 identity deletion.

`./scripts/verify.sh` passed structure checks, Dart formatting, static analysis and all 48 unit/widget tests. The account widget journey cancels once, then confirms deletion after a simulated lost response and verifies the account is signed out. The Android API 35 account integration passed and the debug APK built. The route and cascade were checked against user-service revision `efa952b`. The client-wired inventory is 76/102; staging verification remains 0/102. No real account, Auth0 tenant, deployed service or physical-device deletion was used.

## 2026-12-11 username availability and edits

The live profile editor now normalizes handles to lowercase, validates the service's 3–30 character rule, debounces authenticated availability checks, shows available/taken/offline states, and offers retry. Saving a changed handle requires a successful availability check; a same-handle profile edit skips the check. The user service remains authoritative for uniqueness and its username change interval. Lost profile PATCH responses are reconciled from the owner profile before reporting failure.

Checked request and response DTOs plus taken, free, own-handle, malformed and cooldown behavior against user-service revision `efa952b` (`UserProfileController`, `UpdateProfileRequest`, `UsernameAvailabilityResponse`, `UsernameAndAvatarApiTest`). `./scripts/verify.sh` passed structure checks across 105 Dart files, formatting for 106 Dart files, analysis and all 49 unit/widget tests. Tests cover availability retry, the PATCH contract and recovery after a committed update with a lost response. The Android API 35 native account journey passed, and the debug APK built. The client-wired inventory is 77/102; staging verification remains 0/102. No deployed service or physical device handle change was exercised.

## 2026-12-11 preference reset

Account settings now restores server defaults with one tap and applies the returned preferences and ETag immediately. The reversible action needs no confirmation; failures keep the settings available for retry and revalidate the account-scoped state.

Verified that `DELETE /api/v1/users/me/preferences` returns the default DTO and ETag against user-service revision `efa952b` (`UserPreferencesController`, `UserPreferencesServiceImpl`, `PreferencesApiTest`). The API test covers authenticated DELETE transport and the account journey changes server preferences, restores them, and checks default privacy and notification settings. `./scripts/verify.sh` passed structure checks across 105 Dart files, formatting for 106 Dart files, analysis and all 50 unit/widget tests. The account journey passed on the Android API 35 ARM64 emulator, and the integration run rebuilt the debug APK. Client-wired coverage is 78/102; staging verification remains 0/102. No deployed service or physical device settings reset was exercised.

## 2026-12-11 per-follow live alerts

The server-backed following list now exposes a live-alert control for each person the account follows. The bottom sheet loads the caller-specific mute state, shows a retryable loading error, and writes changes with the service's 204 PATCH. An ambiguous write is reconciled with a fresh GET before reporting failure. The compact sheet keeps the toggle accessible around keyboard insets and smaller screens.

Verified `FollowLiveNotificationsRequest`/`Response`, caller-target authorization, and 204 behavior against user-service revision `efa952b` (`SocialGraphController`, `PreferencesApiTest`). API transport and account-flow checks include a committed mute change with a lost PATCH response. `./scripts/verify.sh` passed source boundaries across 105 Dart files, formatting for 106 Dart files, analysis and all 51 unit/widget tests. The account flow passed on the Android API 35 ARM64 emulator, whose integration run also rebuilt the debug APK. Client-wired coverage is 80/102; staging verification remains 0/102. No real notification delivery or physical-device interaction was exercised.

## 2026-12-11 host room settings and close

Hosts can edit a room's title, pinned topic and stage capacity using the live service. Ambiguous updates reconcile against current room metadata; denied or unapplied updates preserve the server state and the user's draft. Hosts can end a room for everyone through an explicit confirmation. The client stops local capture before the host-only DELETE and clears the app-scoped room session only after closure is confirmed. Close failures preserve an active room for retry. English, French and Arabic strings and a keyboard-aware native sheet are included.

`./scripts/verify.sh` passed source boundary checks across 107 Dart files, formatting for 108 Dart files, static analysis and all 59 unit/widget tests. The tests cover API auth and payloads, update/close success and denial, reconciliation after lost responses, draft retention and an Arabic RTL dark sheet at 320 px. The native account onboarding/sign-out integration passed with controlled services on the Android API 35 ARM64 emulator, and `flutter build apk --no-pub --debug` succeeded. The existing `flutter_webrtc` Kotlin Gradle Plugin warning remains. Host settings and close contracts were checked against live-communication-service revision `93c3f2f`; no deployed service or physical phone was used. The client-wired inventory is 82/102, while staging verification remains 0/102. Flutter found no connected physical iPhone or Pixel.

## 2026-12-11 confirmed host handoff

Hosts can hand room control to another active participant from the participant menu. The privilege transfer requires confirmation. After success, the joined-room snapshot updates the caller's role and removes host-only controls. If the POST response is lost, the app checks the snapshot before showing success; authorization failures keep the existing host state.

`./scripts/verify.sh` passed source boundary checks across 108 Dart files, formatting for 109 Dart files, static analysis and all 63 unit/widget tests. Transfer tests cover the `toUserId` request, denied transfer, a committed transfer with a lost response, cancellation of the confirmation and the new role after success. The native account onboarding/sign-out integration passed on the Android API 35 ARM64 emulator with controlled responses, and the Android debug APK built. The existing `flutter_webrtc` Kotlin Gradle Plugin warning remains. The transfer contract and service authorization were audited against live-communication-service revision `93c3f2f`. Coverage is 83/102 client wired and 0/102 staging verified. No deployed service or physical device was used.

## 2026-12-11 · Paged room audience and host/moderator removal

Added the joined audience’s cursor-based 20-person pages to the native listener sheet, with deduplicated rows, a pinned load-more/retry action, and a recoverable error state that preserves prior pages. Host and permitted moderators can remove and ban an eligible listener after an explicit confirmation. When DELETE has an ambiguous response, the client checks the participant list and refreshes the authoritative room snapshot before updating the sheet.

Checked `AudiencePage`, `ParticipantPreview`, cursor continuation and participant authorization against live-communication-service revision `93c3f2f` (`ParticipantController`, `ParticipantServiceImpl`, `RoomJoinRepository`, `RoomAccessValidator`, `VoiceRoomApiTest`, `RealtimeFeaturesApiTest`). Route tests assert authenticated cursor paging, participant-summary reconciliation and DELETE paths. Widget/provider tests cover pagination retry, retained rows, host confirmation and cancel, committed removal after a lost response, denial recovery, and a 320 px Arabic RTL dark sheet. `./scripts/verify.sh` passed source boundaries across 109 Dart files, formatting for 110 Dart files, static analysis and all 68 unit/widget tests. The controlled account integration passed on the Android API 35 ARM64 emulator, and `flutter build apk --no-pub --debug` succeeded with the existing `flutter_webrtc` Kotlin Gradle Plugin compatibility warning. The client-wired inventory is 86/102; `python3 scripts/check_release.py` remains fail-closed at 0/102 verified against staging. No deployed service or physical phone was used.

## 2026-12-11 paged room discovery

Connected authenticated `GET /api/v1/voice-rooms` cursor pages to the room discovery screen. It loads the first 20 rooms, requests subsequent pages with the server cursor, deduplicates by room ID, merges live room updates and participant counts, and removes closed rooms from loaded pages. A failed next-page request retains prior rooms and can be retried. Discovery search applies across the combined list; pagination controls have clear space below the extended create-room action.

Audited the response and cursor shape against live-communication-service revision `93c3f2f` (`VoiceRoomController.listActiveRooms` and Micronaut `CursoredPage`). The local service filters personal bans after page/cursor generation, which can misalign `content` and `cursors`; this remains recorded in `docs/CONTRACT_GAPS.md` and prevents treating that edge as production verified. `./scripts/verify.sh` passed source boundaries across 110 Dart files, formatting for 111 Dart files, static analysis and all 72 unit/widget tests. `flutter test --no-pub -d emulator-5554 integration_test/account_journey_test.dart` passed on the Android API 35 ARM64 test emulator; `flutter build apk --no-pub --debug` succeeded with the existing `flutter_webrtc` Kotlin Gradle Plugin compatibility warning. Client-wired coverage is 87/102, with 15 operations not integrated. `python3 scripts/check_release.py` remains fail-closed at 0/102 staging-verified operations. No deployed service or physical phone was used.

## 2026-12-11 solo-room keepalive

The joined room now handles the server's `ROOM_IDLE_WARNING` event and presents “Stay live” only when the current room is still solo, the caller remains host, and the event target matches the signed-in profile. The action calls authenticated `POST /api/v1/voice-rooms/{roomId}/keepalive` with no body. A denied or failed call retains the warning for retry; successful server acknowledgement clears it. The client does not calculate the expiry countdown.

Checked `RoomLifecycleGuardian`, `RoomEventType`, `RoomEvents`, the event DTO, `VoiceRoomController.keepalive`, `VoiceRoomServiceImpl.keepalive` and the configured warning TTL against live-communication-service revision `93c3f2f`. `./scripts/verify.sh` passed structure checks across 112 Dart files, formatting for 113 Dart files, static analysis and all 75 unit/widget tests. The focused tests cover the host-targeted event, wrong-room and participant-sent events, authenticated empty-body route, retry after a 503, and a 320 px Arabic dark layout without overflow. The controlled account integration journey passed on the Android API 35 ARM64 test emulator; a fresh debug APK built successfully with the existing `flutter_webrtc` Kotlin Gradle Plugin compatibility warning. Client-wired coverage is 88/102, with 14 operations not integrated. `python3 scripts/check_release.py` remains fail-closed at 0/102 staging-verified operations (exit 1). The keepalive flow was not tested against a deployed service or physical phone.

## 2026-12-11 durable room invitations

People currently in a voice room can search the authenticated people directory and send an explicit invite to an eligible person. The picker filters out the signed-in user, submits one invitation at a time, retains a failed recipient for retry, and marks a recipient after the service accepts the request. Search is debounced, and the localized picker supports English, French and Arabic in a compact RTL layout.

Audited `POST /api/v1/voice-rooms/{roomId}/invites`, its `targetUserId` request, membership/self/ban checks and room notification dispatch against live-communication-service revision `93c3f2f`. Audited the people search contract and room-invite preference, block filtering and deduplication against user-service revision `efa952b`. The widget test checks authenticated search, self exclusion, the invite route and body, a 503 followed by a successful retry, and a 320 px Arabic RTL dark layout. `./scripts/verify.sh` passed structure checks across 114 Dart files, formatting for 115 Dart files, static analysis and all 76 unit/widget tests. The account onboarding/sign-out integration passed on the Android API 35 ARM64 emulator. `flutter build apk --no-pub --debug` succeeded; Flutter continues to warn that `flutter_webrtc` uses the legacy Kotlin Gradle Plugin. Client-wired coverage is 89/102, with 13 operations not integrated. `python3 scripts/check_release.py` remains fail-closed at 0/102 verified against staging (exit 1). The invite flow was tested against controlled mock responses, not a deployed service; no physical phone was used.

## 2026-12-11 targeted Micro-Mic invitation response

Listeners now receive a compact localized prompt when the live service sends them a targeted `MIC_INVITE` event. The client verifies the room, local recipient and listener role, reads the server invite ID, note and expiry, then offers accept or pass. Expired and unrelated events are ignored, prompts expire locally at the server deadline, successful responses reconcile with the joined-room snapshot, failed responses remain retryable, and a server 404 clears an expired invite. English, French and Arabic are included.

Audited `RoomEngagementController`, `EngagementRequests.Answer`, `EngagementServiceImpl.respondToInvite`, `Engagement.Invite`, and `RoomEvents.announceTargetedEngagement` against live-communication-service revision `93c3f2f`. The authenticated response is `POST /api/v1/voice-rooms/{roomId}/stage/invite/respond` with `{id, accept}`. Tests cover room/recipient/sender filtering, event payload parsing, a failed response followed by success and role reconciliation, plus the Arabic RTL prompt at 320 px. `./scripts/verify.sh` passed structure checks across 115 Dart files, formatting for 116 Dart files, static analysis and all 78 unit/widget tests. The account onboarding/sign-out integration passed on the Android API 35 ARM64 emulator. `flutter build apk --no-pub --debug` succeeded with the existing `flutter_webrtc` Kotlin Gradle Plugin warning. Client-wired coverage is 90/102, with 12 operations not integrated. `python3 scripts/check_release.py` remains fail-closed at 0/102 staging-verified (exit 1). The event and response were tested with controlled mock data, not a deployed service or physical phone. The service has no read/replay route for an invite missed while offline; this remains a documented contract gap.

## 2026-12-12 Micro-Mic soft-pass timing and extension

The active Micro-Mic speaker sees the server-provided remaining time, aligned with the service’s `serverNow`. At zero, the speaker can add 30 seconds; hosts and moderators can extend an eligible Micro-Mic speaker from participant actions. The extension stays service-authoritative and updates the speaker attributes/realtime state. The client does not force the speaker off stage at the soft deadline. English, French and Arabic labels are included.

Audited `RoomEngagementController.extend`, `EngagementServiceImpl.extendMicroMic`, `EngagementRepository.extendMicro`, `room_mic_pass.lua`, `RoomParticipantAttributes` and `StageSeatCoordinator` against live-communication-service revision `93c3f2f`. The authenticated extension route is `POST /api/v1/voice-rooms/{roomId}/stage/micro-mic/extend/{targetUserId}` with no body. Tests cover server-timestamp countdown/expiry, a failed extension and retry, the no-body request, and a host extending a participant from a compact Arabic RTL menu. `./scripts/verify.sh` passed structure checks across 115 Dart files, formatting for 116 Dart files, static analysis and all 80 unit/widget tests. The account onboarding/sign-out integration passed on the Android API 35 ARM64 emulator. `flutter build apk --no-pub --debug` succeeded; the existing `flutter_webrtc` Kotlin Gradle Plugin warning remains. Client-wired coverage is 91/102, with 11 operations not integrated. `python3 scripts/check_release.py` remains fail-closed at 0/102 staging-verified (exit 1). The Micro-Mic service calls used controlled mock responses; no deployed service or physical phone was used. Network-mode handling remains the next unintegrated room-stage operation.

## 2026-12-12 adaptive room audio bandwidth

The app now reports local LiveKit connection-quality changes to the room service. When quality becomes poor or lost, it keeps the active speaker and two primary microphone tracks subscribed and asks the service to prune other subscribed audio tracks. When quality recovers, it asks the service to restore its remembered tracks. Reports are deduplicated and spaced at least three seconds apart, track lists obey the server’s 20-item limit, and no low-bandwidth request is sent when there are no secondary tracks to prune.

Audited `StageController.updateNetworkMode`, `NetworkModeRequest`, `StageServiceImpl.updateNetworkMode`, and the service’s bounded-track tests against live-communication-service revision `93c3f2f`. The authenticated route is `POST /api/v1/voice-rooms/{roomId}/stage/network-mode` with `mode`, `secondaryTrackSidsToDrop`, and `primaryTrackSidsToKeep`. Unit tests verify local-quality filtering, active-speaker/primary selection, the authenticated payload, duplicate suppression and restoration after the three-second rate limit. `./scripts/verify.sh` passed structure checks across 115 Dart files, formatting for 116 Dart files, static analysis and all 81 unit/widget tests. The account onboarding/sign-out integration passed on the Android API 35 ARM64 emulator. `flutter build apk --no-pub --debug` succeeded; Flutter still reports the existing `flutter_webrtc` Kotlin Gradle Plugin compatibility warning. Client-wired coverage is 92/102, with 10 operations not integrated. `python3 scripts/check_release.py` remains fail-closed at 0/102 staging-verified (exit 1). Network transitions and subscription requests were tested with controlled LiveKit/service fakes, not a deployed service or poor-network physical device.

## 2026-12-12 visibility-aware room presence

The people directory now batches current room-presence lookups and shows a direct room-entry action for members whose live status the service allows the viewer to see. Public profiles use the single-user presence route for the same action. Offline or privacy-hidden members receive no room link, and a presence-service failure does not block the people list or profile. English, French and Arabic include the action label.

Audited `VoiceRoomController` presence routes, `BatchPresenceRequest`, `UserLivePresenceResponse`, and `RoomPresenceServiceImpl` visibility filtering against live-communication-service revision `93c3f2f`. `test/member_presence_test.dart` verifies the batch body and auth header, direct room entry from a people row and public profile, the single-user route, privacy-hidden/offline handling, optional failure recovery, and a 320 px Arabic RTL layout. `./scripts/verify.sh` passed structure checks across 116 Dart files, formatting for 117 Dart files, static analysis and all 86 unit/widget tests. The account onboarding/sign-out integration passed on the Android API 35 ARM64 emulator. `flutter build apk --no-pub --debug` succeeded; the existing `flutter_webrtc` Kotlin Gradle Plugin warning remains. Client-wired coverage is 94/102, with 8 operations not integrated. `python3 scripts/check_release.py` remains fail-closed at 0/102 staging-verified (exit 1). Presence used controlled responses, not a deployed service; no physical phone was connected.

## 2026-12-12 authored word chains

Room hosts and moderators can now author a word challenge with up to nine queued clues after the opening clue. The active clue displays the server's chain progress; managers can advance after revealing the answer or stop the remaining chain with confirmation. Draft clues stay available while the author switches the chain option off and on. English, French and Arabic include the authoring, progress and action labels.

Audited `EngagementController`, `EngagementRequests.WordChain`, `QuizChainAction`, `EngagementRepository`, `EngagementServiceImpl`, and the `word-next`/`word-stop` actions against live-communication-service revision `93c3f2f`. Tests cover the start payload, authenticated advance, a failed advance followed by retry and returned progress, host-only controls, and confirmation before stopping. `./scripts/verify.sh` passed structure checks across 117 Dart files, formatting for 118 Dart files, static analysis and all 89 unit/widget tests. The account onboarding/sign-out integration passed on the Android API 35 ARM64 emulator. `flutter build apk --no-pub --debug` succeeded; the existing `flutter_webrtc` Kotlin Gradle Plugin warning remains. Client-wired coverage is 96/102, with 6 operations not integrated. `python3 scripts/check_release.py` remains fail-closed at 0/102 staging-verified (exit 1). Word-chain calls used controlled service responses, not a deployed service; no physical phone was connected.

## 2026-12-12 native language in room rosters

Active speakers, raised hands and listeners now show each visible participant's native language in the live room roster. Labels follow the selected app language, and the compact roster remains readable in Arabic RTL. The value comes directly from the live participant snapshot, so this adds no extra network request or local profile cache.

Verified the `ParticipantPreview.nativeLanguage` response used by joined-room speakers, hand-raise profiles and audience pages against live-communication-service revision `93c3f2f`. Widget tests verify English labels, Arabic RTL labels at 320 px and room roster rendering. `./scripts/verify.sh` passed structure checks across 118 Dart files, formatting for 119 Dart files, static analysis and all 91 unit/widget tests. The account onboarding/sign-out integration passed on the Android API 35 ARM64 emulator. `flutter build apk --no-pub --debug` succeeded; the existing `flutter_webrtc` Kotlin Gradle Plugin warning remains. No deployed service or physical phone was used.

## 2026-12-12 room roster readability

Split the dense room roster implementation into focused widgets for speakers, raised hands, audience preview, the paged audience sheet, participant actions and native-language labels. Replaced positional widget constructors with named parameters and expanded nested action handling into small methods. This was a readability refactor; the existing roster and moderation flows were retained.

`./scripts/verify.sh` passed structure checks across 122 Dart files, formatting for 123 files, static analysis and all 92 unit/widget tests. The roster language, audience moderation, host transfer, stage management and microphone test suites all ran as part of the full suite. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 room conversation readability

Restructured the room conversation widget into named sections for poll voting, chat topic, muted members, comments, reactions and the composer. Comment actions now use a typed enum, with their confirmation and server calls handled in explicit branches. Existing user-visible behavior and service routes were retained.

`./scripts/verify.sh` passed structure checks across 122 Dart files, formatting for 123 files, static analysis and all 92 unit/widget tests. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 live voice event readability

Separated room event decoding for Micro-Mic invites, solo-room idle warnings and reactions into focused handlers. Centralized the supported room reaction codes and their emoji mapping so client validation and event display use the same list. Event filtering, invite expiry, reaction limits and refresh behavior were retained.

`./scripts/verify.sh` passed structure checks across 122 Dart files, formatting for 123 files, static analysis and all 92 unit/widget tests, including the realtime invite, keepalive, reaction and microphone coverage. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 room settings reconciliation readability

Separated room settings submission, matching a committed change after an ambiguous response, and applying returned room metadata into named helpers. The host authorization gate, retry/error behavior, and server-authoritative metadata remain unchanged.

`./scripts/verify.sh` passed structure checks across 122 Dart files, formatting for 123 files, static analysis and all 92 unit/widget tests. This includes the host settings tests for success, a lost response and a rejected update. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 room closure recovery readability

Separated the local microphone stop, authoritative room-close request and response reconciliation, and local session cleanup into named provider methods. A close is still treated as successful only after the service accepts it or a room read confirms it is already closed; ambiguous outcomes retain the session.

`./scripts/verify.sh` passed structure checks across 122 Dart files, formatting for 123 files, static analysis and all 92 unit/widget tests, including host close success, denial and lost-response recovery. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 participant action recovery readability

Moved host-transfer confirmation after an ambiguous response and participant-presence checks after a failed removal request into named provider helpers. The same authoritative refresh and participant-list checks continue to decide whether each action succeeded.

`./scripts/verify.sh` passed structure checks across 122 Dart files, formatting for 123 files, static analysis and all 92 unit/widget tests, including successful and denied host transfers and participant removal recovery. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 member directory readability

Moved the live-notification preference sheet into its own people widget and split the directory screen into search, paged results, empty state, member row and row-action builders. Renamed the debounce timer, extra page list and in-flight follow set to describe their roles. Directory behavior and service calls were retained.

`./scripts/verify.sh` passed structure checks across 123 Dart files, formatting for 124 files, static analysis and all 92 unit/widget tests. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 feature UI boundaries and shared components

Moved profile load/save/delete recovery and username availability calls into the profile provider. Moved relationship, notification, activity and discovery page operations behind feature providers/controllers, and passed room invitation actions into the sheet. Split the profile editor into a stateful flow and callback-driven form. Split account preferences into a callback-driven form, made stage actions callback-driven, moved room host departure into its own sheet, and reused a room participant tile across speaker and audience lists. Updated the architecture guide with current feature ownership, smart-container/view responsibilities and shared UI boundaries.

`./scripts/verify.sh` passed local import and feature-boundary checks across 132 Dart files, formatting checks across 133 Dart files, static analysis and all 92 unit/widget tests. The full suite includes account deletion recovery, username availability, discovery pagination, room invitations and word-chain activity flows. No emulator, physical-device or staging run was performed for this source-only refactor.
