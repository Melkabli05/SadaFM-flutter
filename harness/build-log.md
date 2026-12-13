# Build log
| Phase | Status |
|---|---|
| 00 Foundation verification | Blocked: Flutter SDK unavailable in artifact creation environment |
| 01–07 Production integration | Not started |

## Starter v0.2
Local demo source revised across theme, discovery, rooms, activity preview, people, messaging, alerts, profile and settings. Repository harness added. Static archive and localization checks performed before packaging; Flutter compilation, analyzer, widget tests and native visual inspection are not yet performed. No production service was accessed. Record actual verification here after running bootstrap and verification.

## v0.3 contract alignment
Added normalized route inventory (102 distinct client method/path operations), contract gaps, realtime ownership, acceptance criteria and audit phase. No server calls, no Flutter compile/test. Demo room now enforces 500-character comment limit and uses consistent confirmation for minimized-room leave. Static checks only.

## v0.4 feature implementation audit
Inspected v0.3 source; improved local feature code, added `http` transport and initial route adapters, wrote regression and HTTP request tests. See `docs/IMPLEMENTATION_STATUS.md`. GitHub connector did not return audited source. Flutter/Dart SDK unavailable: no compilation, formatting, analyzer or test claims. API coverage remains not integrated. Release audit intentionally fails. No repository pushes or deployments performed.

## v0.5 architecture refactor
- Extracted the exact v0.4 archive; reorganized ten implemented feature modules, split models/providers/screens, extracted domain widgets and relocated HTTP route adapters by feature. Updated route and test imports. Kept shared HTTP transport, UI routes, provider identifiers, ARB resources and dependency constraints.
- `python3 scripts/check_structure.py`: passed local import/boundary checks. Compared existing adapter method names against v0.4: all retained. ARB resources unchanged byte-for-byte.
- Flutter/Dart unavailable: compilation, formatting, analysis, automated tests and device checks not run. No production API coverage promoted. Auth/onboarding and private messaging backend remain unresolved.

## v0.6 — Mobile UX source redesign
Input: actual v0.5 ZIP. Forest & Sand theme, discovery ordering and creation sheet, adaptive stage, room and chat drafts, shared minimized room controls, activity sheet, profile/connection/notification/settings refinements and achievement preview. Four new matching localized keys. No new runtime dependency. API adapters and inventories unchanged. Static checks documented in docs/V06_VERIFICATION.md. Flutter/Dart missing; formatter, analyzer, Flutter tests and device verification not run. No production integration claimed.

## 2026-12-11 · v0.6 Dart formatting

Using Dart SDK 3.14.3 and the project’s language version and lint configuration, `dart format lib test` changed 52 of 54 files. A second pass with `dart format --output=none --set-exit-if-changed lib test` found zero changes. All 54 workspace files matched the verified output byte for byte. `./scripts/verify.sh` passed the import and feature boundary checks, then stopped because the Flutter SDK was unavailable. Flutter analysis and tests did not run.

## 2026-12-11 · Native application and connected journeys

The default entry uses native Auth0, owner profile creation, account-scoped HTTP clients and separate user and room service origins. The Forest & Sand interface supports live room discovery, muted room entry, navigation with an active session, stage requests and invitations, Micro-Mic, comments, comment hearts, activities and polls. Account surfaces use the server for matchmaking, follow and block relationships, preferences, notification inbox and achievement progress. The original fixture experience has its own preview entry. No private-message backend was found.

Contract inspection used user-service revision `efa952b` and live-communication-service revision `93c3f2f`. The user service returns summaries from the blocks operation. Only the owner-specific problem type for a missing profile opens onboarding.

- The baseline `flutter test` ran 18 tests successfully. The expanded `./scripts/verify.sh` on Flutter 3.50.3 passed structure, formatting, analysis and 24 tests. Those include a controlled sign-in, profile creation, discovery, profile and sign-out journey, Arabic RTL on a 320-pixel layout with 200% text, split UTF-8 SSE, room snapshot replacement and reconciliation after a lost profile write.
- Service responses and credentials in the new account journey test are controlled fixtures. No production service or Auth0 tenant was contacted. The release audit remains blocked pending staging verification.
- No physical Android or iOS device was connected. Full Xcode is unavailable. On an Android API 35 ARM64 emulator configured as a Pixel 8a, `flutter test --no-pub -d emulator-5592 integration_test/account_journey_test.dart` built and installed the native runner and passed the onboarding and sign-out test with controlled services. A separate serial `flutter build apk --no-pub --debug` built the application APK.

## 2026-12-11 · Notification actions

Opening an alert takes the reader to the referenced room or follower profile. The room details screen recognizes the service’s ended-room response. Read state, individual deletion and clearing history use the inbox API. Removing history requires confirmation. The inventory records both deletion operations as wired on the client.

The 24 unit and widget tests and static analysis passed via `./scripts/verify.sh`. The expanded account journey exercised opening an invitation, marking it read, returning from an ended room, cancelling and confirming deletion, then clearing the inbox. `flutter test --no-pub -d emulator-5592 integration_test/account_journey_test.dart` passed on the Android API 35 emulator using controlled service responses. The test records the request filter and asserts it after the interaction.

## 2026-12-11 · Stage management

The stage displays host and moderator roles. Hosts and moderators can manage a speaker or withdraw a pending invitation. Moderators in the audience can claim a free seat. Host-only moderator grants require confirmation. Removing a host mute restores permission to speak and leaves microphone activation to the participant. The API inventory now uses the moderator route declared by the communication service’s StageController at revision `93c3f2f`.

`./scripts/verify.sh` passed formatting, analysis and 26 tests. The stage tests check protected targets, cancelled and confirmed grants, mute requests and server-snapshot reconciliation. Their transport is controlled. Two-device audio and moderation against deployed services remain pending.

## 2026-12-11 · Microphone consent and recovery

Room entry leaves audio capture off. A speaker can mute locally from the room or the minimized session, including during network recovery. If the mute request fails, capture stays off and the next snapshot retries the server write. An operating-system denial and unavailable capture show distinct feedback. A revoked permission or host mute stops local capture. Restoring permission requires a fresh tap to speak.

`./scripts/verify.sh` passed static analysis and 31 tests. Five new tests drive the room controller with controlled LiveKit and HTTP transports, including withdrawing consent before an unmute response and retrying an unsuccessful mute write. These tests do not exercise native audio hardware.

## 2026-12-11 · Native Forest & Sand identity

Replaced the Flutter template launch icons and splash screens with the existing SadaFM three-bar mark. Android adaptive launch and app icons and the iOS app icons use Forest & Sand colors. Light and dark assets are supplied for the native launch mark. The signed-out screen selects the matching mark with the active theme. The brand files rasterize and the Dart formatting, analysis and 31 tests passed before the Android rebuild. Full Xcode is unavailable here, so iOS asset catalog compilation remains unverified.

The native Android debug APK rebuilt successfully after the launch and adaptive icon changes using `flutter build apk --no-pub --debug`. The build completed on its first retry after a transient GitHub release download error.

## 2026-12-11 · Language exchange and account preferences

Onboarding and account profile language selection now include sixteen common language options. Existing profile languages still come from the user service. Settings now save theme and interface language, who can send room invitations, online visibility, and four notification preferences through the user's preference API. Alert taps open a follower profile or the referenced live room, while history deletion and individual deletion call the corresponding service operations.

./scripts/verify.sh passed import boundaries, formatting for 97 Dart files, static analysis and all 31 tests. On the Android API 35 emulator, the expanded native account integration test built and passed. The controlled integration includes sign-in, onboarding, language selection, opening and removing an alert, clearing history, updating privacy and alert preferences, and sign-out. The Android debug APK builds successfully.

python3 scripts/check_release.py remains fail-closed at 0/102 operations verified against staging. The inventory labels 62 operations as client-wired with source evidence. No deployed service or Auth0 tenant was used for this test. No physical iPhone or Pixel is connected, and this host has no full Xcode. Real account, live-audio hardware, remote-event and notification-delivery tests remain pending. The two available services expose no private-message backend, so private messaging remains disabled in the live app and available only in the explicit local preview.

## 2026-12-11 · Live-room reactions

Added the native reaction picker for joined rooms and sends its selected enum to the authenticated room API. It displays short-lived reaction bursts received on `room-events`; events are accepted only from LiveKit's server/hidden sender identity, for the current room, and for known service enums. The UI provides localized labels and honors the reduced-motion setting. Verified the `/api/v1/voice-rooms/{roomId}/reactions` route, `202` response, enum list and event envelope against live-communication-service revision `93c3f2f` (`ReactionController`, `Reaction`, `RoomEvents`).

The focused transport, picker and LiveKit event tests pass, including wrong-room, unsupported-enum and participant-sent event rejection. `./scripts/verify.sh` passed formatting on 99 Dart files, static analysis and all 34 unit/widget tests. The native account integration journey passed on the Android API 35 ARM64 emulator (`emulator-5592`) using controlled Auth0 and service responses; the Android debug APK built successfully. The Flutter/Gradle commands used the configured project cache because the machine-wide `~/.gradle/init.gradle` injects a repository that conflicts with the Flutter plugin loader. No project build configuration was changed for that environment workaround. `python3 scripts/check_release.py` remains fail-closed at 0/102 operations verified against staging. Realtime behavior against a deployed service and audio/event exchange between physical devices remain unverified.

## 2026-12-11 · Room chat moderation and recovery

Completed the existing service's host-only chat controls: pin and clear the chat topic, pin and unpin a comment, mute and restore a member's comment access, and delete a comment for everyone. The screen reflects each result from the next server snapshot, explains when the current user is muted, and keeps the host-only controls hidden from speakers and listeners. Deleting a comment and muting a member require an explicit confirmation; unpinning, restoring comments and topic edits remain reversible without extra prompts. The topic editor owns its text controller for the full native bottom-sheet lifecycle.

Checked all seven routes, the 200-character topic limit, host-only permissions and room chat DTO fields against live-communication-service revision `93c3f2f` (`CommentController`, `CommentService`, `ChatState`, `RoomComment`, `PinTopicRequest`). The new API and widget tests verify route payloads, host actions, permission visibility, cancellation, confirmed deletion and reconciliation. `./scripts/verify.sh` passed formatting on 100 Dart files, static analysis and all 37 unit/widget tests. The controlled native account journey passed on the Android API 35 emulator and the Android debug APK rebuilt successfully. The client-wired inventory is 70/102. The release audit remains 0/102 verified against staging; deployed-service and physical-device moderation are unverified.

## 2026-12-11 · Native profile photos

Added owner avatar upload through the native gallery picker and the authenticated user-service route. The client sends raw JPEG/PNG bytes, validates the actual image signature and 5 MB limit, refreshes the profile after upload, and reconciles ambiguous failures before reporting an error. Versioned public avatars now appear in owner and public profiles, people and blocked-member lists, discovery hosts, and live room participants. Existing avatar URLs resolve only over HTTPS, and relative service paths use the configured user-service origin. Verified the raw upload body, response `avatarUrl`, versioned public route, 5 MB service limit and accepted formats against user-service revision `efa952b`.

`./scripts/verify.sh` passed source-boundary checks, formatting for 102 Dart files, static analysis and all 44 unit/widget tests. New coverage checks the native picker settings, cancellation, iPhone HEIC source metadata with JPEG output bytes, unsupported bytes, the 5 MB limit, URL resolution and authenticated raw upload transport. The controlled account journey passed on the Android API 35 ARM64 emulator. A fresh Android debug APK built successfully using the project-specific Gradle cache to bypass the machine-wide repository override. The client-wired inventory is 72/102; `python3 scripts/check_release.py` correctly remains fail-closed at 0/102 verified against staging. The account integration did not open the native photo picker. No physical iPhone or Pixel is connected; full Xcode, live services and Auth0 tenant verification remain unavailable.

## 2026-12-11 · Profile language matrix

Connected owner and public language matrix reads to the user service, including sorted native languages and learning-language proficiency. The profile now uses one server-backed list for both views. Owners can add learning languages (defaulting to the service's `BEGINNER`), change among `BEGINNER`, `INTERMEDIATE`, `ADVANCED` and `FLUENT`, and remove listed learning languages. Primary native languages have no removal control, and the service rejects their removal. Every successful write refreshes the matrix; an ambiguous response is reconciled from the current matrix before showing an error. Empty, loading and retry states are covered. Level and management labels are localized in English, French and Arabic.

Verified the `LanguageMatrixResponse`, `LanguageEntryResponse`, four proficiency enums, `/me/languages`, `/{userId}/languages`, POST upsert behavior and DELETE protection against user-service revision `efa952b` (`UserProfileController`, `LanguageServiceImpl`, `LanguageApiTest`). `./scripts/verify.sh` passed import boundaries, formatting for 106 Dart files, analyzer and all 47 unit/widget tests. The controlled account widget journey added German, promoted it to fluent and removed it through fake HTTP responses. A widget test recovers from a failed public matrix read on retry. The native account onboarding integration passed on the Android API 35 ARM64 emulator, and the Android debug APK rebuilt. The client-wired inventory is 75/102; the release audit still reports 0/102 verified against staging. Public profile matrix access and physical-device edits were not exercised on deployed services.

## 2026-12-11 · Confirmed account deletion

Added an explicit permanent-deletion action under live account settings. The confirmation states that the SadaFM profile, languages, relationships and blocks are removed, and that Auth0 identity deletion depends on server configuration. Deletion is unavailable during an active or connecting room; the user can return to the room and leave it first. The client calls `DELETE /api/v1/users/me`, reads the profile after an ambiguous failure, treats the service's `user-not-found` response as confirmed deletion, and signs out. Cancel leaves the account intact.

Audited idempotency, profile/social/language/block effects, 204 behavior and best-effort Auth0 deletion against user-service revision `efa952b` (`UserProfileController`, `UserServiceImpl`, `Auth0IdentityDeleter`, `AccountDeletionApiTest`). The API test checks the authenticated DELETE route. The account widget journey cancels, then simulates a lost DELETE response after server deletion and verifies the GET reconciliation and local sign-out. `./scripts/verify.sh` passed import boundaries, formatting for 106 Dart files, analysis and all 48 unit/widget tests. The Android API 35 native account integration passed, and `flutter build apk --no-pub --debug` succeeded. The client-wired inventory is 76/102; the release audit remains 0/102 against staging. No real account, Auth0 tenant, deployed service or physical-device deletion was used.

## 2026-12-11 · Username availability and profile edits

Added a lowercase username field to the live profile editor with the service's 3–30 character validation, 350 ms debounce, authenticated availability check, taken/available/offline feedback, and a retry control. A changed handle cannot be submitted until availability succeeds. Same-handle edits skip the check. The PATCH includes the username only when changed; the user service enforces uniqueness and its configured cooldown. If a PATCH response is lost, the app reloads the owner profile and accepts the edit only when the submitted name, bio and handle are present.

Verified the DTO, route permissions, response and cooldown/error contract against user-service revision `efa952b` (`UserProfileController`, `UpdateProfileRequest`, `UsernameAvailabilityResponse`, `UsernameAndAvatarApiTest`). The API transport test covers the query and PATCH body. The account journey covers a failed availability read and retry, successful edit, and committed PATCH with a lost response. `./scripts/verify.sh` passed import boundaries across 105 Dart files, formatting for 106 Dart files, analysis and all 49 unit/widget tests. The same account journey passed on the Android API 35 ARM64 emulator, and `flutter build apk --no-pub --debug` succeeded. Client-wired coverage is 77/102; the release gate remains 0/102 verified against staging. No deployed endpoint or physical phone was used.

## 2026-12-11 · Preference reset

Added a restore-default-settings action to account settings. It calls authenticated `DELETE /api/v1/users/me/preferences`, applies the returned defaults and ETag to Riverpod state, shows a brief success message, and displays recoverable request errors. The operation has no confirmation prompt because each setting is reversible in the same screen.

Checked the endpoint response and ETag behavior against user-service revision `efa952b` (`UserPreferencesController`, `UserPreferencesServiceImpl`, `PreferencesApiTest`). API transport coverage verifies the DELETE method, path, auth header and returned default theme. The account journey changes invite privacy and mentions, resets preferences, verifies the default privacy and notification values, and continues through account deletion. `./scripts/verify.sh` passed import boundaries across 105 Dart files, formatting for 106 Dart files, analysis and all 50 unit/widget tests. The full account journey passed on the Android API 35 ARM64 emulator, and the integration build generated the debug APK. Client-wired coverage is 78/102; staging release verification remains 0/102. No staging, deployed endpoint or physical phone was used.

## 2026-12-11 · Per-follow live alerts

Added a contextual live-alert control to each followed person in the server-backed following list. It reads the caller-specific `muted` flag and writes the inverse of the visible enabled switch with `PATCH {"muted": boolean}`. Loading failures offer retry. If the server applies a change but the response is lost, the sheet re-reads the preference and reflects the saved state. The compact, scrollable sheet uses safe-area and keyboard insets.

Audited route access, request/response DTOs and 204 behavior against user-service revision `efa952b` (`SocialGraphController`, `FollowLiveNotificationsRequest`, `FollowLiveNotificationsResponse`, `PreferencesApiTest`). API transport checks GET/PATCH auth, path and body; the account journey verifies initial enabled state and recovery of a committed mute after a simulated lost response. `./scripts/verify.sh` passed import boundaries across 105 Dart files, formatting for 106 Dart files, analysis and all 51 unit/widget tests. The account journey passed on the Android API 35 ARM64 emulator and the integration run built the debug APK. Client-wired coverage is 80/102; release verification remains 0/102 against staging. No deployed service or physical phone alert was exercised.

## 2026-12-11 · Host room settings and close

Added a host-only room settings sheet for title, pinned topic and stage capacity (2–12 seats). Settings use `PATCH /api/v1/voice-rooms/{roomId}` and reconcile an ambiguous response against room metadata before reporting success. “End room for everyone” requires explicit confirmation, stops local capture, calls the host-only DELETE and clears the app-scoped room session only after a successful response or a confirmed room-not-found read. Failures retain the form draft and active session for retry. The sheet uses localized English, French and Arabic text and scrolls with keyboard/safe-area insets.

Audited `VoiceRoomController`, `UpdateVoiceRoomRequest`, `VoiceRoomResponse` and the existing host authorization/update/close tests against live-communication-service revision `93c3f2f`. Client tests cover PATCH/DELETE paths and auth, a committed setting update with a lost response, a denied update that stays unsaved, a committed close with a lost response, a denied close that retains the session, a failed-save retry that preserves its draft, explicit close confirmation and a 320 px Arabic RTL dark sheet. `./scripts/verify.sh` passed structure checks across 107 Dart files, formatting for 108 Dart files, static analysis and all 59 unit/widget tests. The native account onboarding/sign-out integration passed on the Android API 35 ARM64 emulator with controlled services. `flutter build apk --no-pub --debug` succeeded; Flutter emitted its existing `flutter_webrtc` Kotlin Gradle Plugin compatibility warning. Client-wired coverage is 82/102; `python3 scripts/check_release.py` remains correctly blocked at 0/102 verified against staging. No deployed service or physical phone was used; Flutter found no connected physical Android or iOS device.

## 2026-12-11 · Confirmed host handoff

Added host-to-participant transfer from the participant action menu. It is shown only while the caller has the host role and the target is another active participant. A confirmation explains the room-management privileges being transferred. The app calls `POST /api/v1/voice-rooms/{roomId}/transfer-host` with `toUserId`, then refreshes the authoritative room snapshot so the prior host's controls are removed. A lost response is accepted only when the refreshed snapshot shows the target as host and the caller no longer as host; denied transfers retain the current role.

Audited `VoiceRoomController`, `TransferHostRequest`, the active-participant and host authorization checks, 204 response, and existing transfer recovery/concurrency tests against live-communication-service revision `93c3f2f`. Tests cover the authenticated route/body, denial, committed transfer with a lost response, confirmation/cancel and role refresh. `./scripts/verify.sh` passed boundaries across 108 Dart files, formatting for 109 Dart files, analysis and all 63 unit/widget tests. The controlled account onboarding/sign-out integration passed on the Android API 35 ARM64 emulator; `flutter build apk --no-pub --debug` succeeded with the existing `flutter_webrtc` Kotlin Gradle Plugin compatibility warning. Client-wired coverage is 83/102; staging verification remains 0/102. No deployed service or physical device was used.

## 2026-12-11 · Paged room audience and host/moderator removal

Added the joined audience’s cursor-based 20-person pages to the native listener sheet, with deduplicated rows, a pinned load-more/retry action, and a recoverable error state that preserves prior pages. Host and permitted moderators can remove and ban an eligible listener after an explicit confirmation. When DELETE has an ambiguous response, the client checks the participant list and refreshes the authoritative room snapshot before updating the sheet.

Checked `AudiencePage`, `ParticipantPreview`, cursor continuation and participant authorization against live-communication-service revision `93c3f2f` (`ParticipantController`, `ParticipantServiceImpl`, `RoomJoinRepository`, `RoomAccessValidator`, `VoiceRoomApiTest`, `RealtimeFeaturesApiTest`). Route tests assert authenticated cursor paging, participant-summary reconciliation and DELETE paths. Widget/provider tests cover pagination retry, retained rows, host confirmation and cancel, committed removal after a lost response, denial recovery, and a 320 px Arabic RTL dark sheet. `./scripts/verify.sh` passed source boundaries across 109 Dart files, formatting for 110 Dart files, static analysis and all 68 unit/widget tests. The controlled account integration passed on the Android API 35 ARM64 emulator, and `flutter build apk --no-pub --debug` succeeded with the existing `flutter_webrtc` Kotlin Gradle Plugin compatibility warning. The client-wired inventory is 86/102; `python3 scripts/check_release.py` remains fail-closed at 0/102 verified against staging. No deployed service or physical phone was used.

## 2026-12-11 · Paged room discovery

Connected the authenticated `GET /api/v1/voice-rooms` cursor page to native discovery. The screen merges first and subsequent HTTP pages by room ID with realtime room updates, participant counts and close events; retrying a failed next page keeps existing rows. Search uses the merged directory. Pagination remains reachable below the create-room extended FAB.

Checked `VoiceRoomController.listActiveRooms` and Micronaut `CursoredPage` in live-communication-service revision `93c3f2f`. The service filters personal bans after cursor generation, which can misalign content and cursors; see `docs/CONTRACT_GAPS.md`. `./scripts/verify.sh` passed source boundaries across 110 Dart files, formatting for 111 Dart files, analyzer and all 72 unit/widget tests. `flutter test --no-pub -d emulator-5554 integration_test/account_journey_test.dart` passed on the Android API 35 ARM64 emulator. A fresh `flutter build apk --no-pub --debug` succeeded; the existing `flutter_webrtc` Kotlin Gradle Plugin compatibility warning remains. Client-wired coverage is 87/102, while the fail-closed release audit reports 0/102 verified against staging. No deployed service or physical device was used.

## 2026-12-11 · Solo-room keepalive

Handled the live room's `ROOM_IDLE_WARNING` event and added a localized “Stay live” action for the matching signed-in host while the room remains solo. It sends `POST /api/v1/voice-rooms/{roomId}/keepalive`; the server owns the 60-second-default warning TTL and closure. Failed requests keep the warning and allow a safe retry. Successful 204 response clears it. English, French and Arabic strings are included; no client countdown is shown.

Audited `RoomLifecycleGuardian`, `RoomEventType`, `RoomEvents`, `RoomRealtimeEvent`, `VoiceRoomController.keepalive`, `VoiceRoomServiceImpl.keepalive`, and `VoiceRoomProperties` against live-communication-service revision `93c3f2f`. `./scripts/verify.sh` passed source boundaries across 112 Dart files, formatting for 113 Dart files, analyzer and all 75 unit/widget tests. New focused checks cover room/host targeting, untrusted participant events, authenticated empty-body transport, retry after 503 and Arabic RTL dark layout at 320 px. The controlled account onboarding integration passed on the Android API 35 ARM64 emulator; `flutter build apk --no-pub --debug` succeeded with the existing `flutter_webrtc` Kotlin Gradle Plugin compatibility warning. Client-wired coverage is 88/102; the fail-closed release audit reports 0/102 verified against staging. No deployed service or physical-device keepalive was exercised.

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

Verified the `ParticipantPreview.nativeLanguage` response used by joined-room speakers, hand-raise profiles and audience pages against live-communication-service revision `93c3f2f`. Widget tests verify English labels, Arabic RTL labels at 320 px and room roster rendering. `./scripts/verify.sh` passed structure checks across 118 Dart files, formatting for 119 Dart files, static analysis and all 91 unit/widget tests. The account onboarding/sign-out integration passed on the Android API 35 ARM64 emulator. `flutter build apk --no-pub --debug` succeeded; the existing `flutter_webrtc` Kotlin Gradle Plugin warning remains. `flutter devices` found the emulator but no physical iPhone or Pixel. `xcodebuild -version` could not run because only Command Line Tools are selected; no deployed service or physical phone was used.

## 2026-12-12 room comment draft recovery

The room chat composer has regression coverage for retaining an unsent draft after a service error and clearing it only after the retry is accepted. The test verifies that the retry sends the trimmed text and then uses the refreshed room snapshot as the displayed message.

`flutter test --no-pub test/room_chat_moderation_test.dart --plain-name 'a failed room comment keeps its draft until retry succeeds'` passed. The subsequent `./scripts/verify.sh` passed structure checks across 118 Dart files, formatting for 119 files, static analysis and all 92 unit/widget tests. This was a test-only change; no new Android emulator, physical-device or staging run was performed.

## 2026-12-12 room roster readability

Separated speaker rows, raised hands, audience preview, paged audience, participant actions and native-language subtitle rendering into focused widgets. Updated widget construction to use named arguments and simplified the moderator action flow without changing server calls or authorization rules.

`./scripts/verify.sh` passed structure checks across 122 Dart files, formatting for 123 files, static analysis and all 92 unit/widget tests. The full suite includes the roster language, audience moderation, host transfer, stage management and microphone coverage. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 room conversation readability

Split the conversation build into explicit poll, topic, muted-member, comment, reaction and composer sections. Replaced untyped action strings with `_CommentAction` and kept confirmation before deleting a comment or muting a member.

`./scripts/verify.sh` passed structure checks across 122 Dart files, formatting for 123 files, static analysis and all 92 unit/widget tests. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 live voice event readability

Extracted Micro-Mic invite, solo-room idle-warning and reaction parsing from the provider's realtime event dispatcher. Centralized supported reaction codes with their emoji mapping and reused it for server submission validation.

`./scripts/verify.sh` passed structure checks across 122 Dart files, formatting for 123 files, static analysis and all 92 unit/widget tests. The full suite includes realtime invite, keepalive, room reaction and microphone coverage. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 room settings reconciliation readability

Extracted settings submission, server comparison after ambiguous updates, and joined-room metadata replacement into named provider helpers. Authorization and retry behavior remain unchanged.

`./scripts/verify.sh` passed structure checks across 122 Dart files, formatting for 123 files, static analysis and all 92 unit/widget tests, including host settings success, lost-response recovery and rejection coverage. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 room closure recovery readability

Moved microphone shutdown, server close confirmation and local session cleanup into focused provider methods while preserving server-authoritative close recovery.

`./scripts/verify.sh` passed structure checks across 122 Dart files, formatting for 123 files, static analysis and all 92 unit/widget tests. The suite includes host close success, denial and lost-response recovery. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 participant action recovery readability

Extracted host-transfer role reconciliation and participant-list checks after a failed kick into named helpers, preserving the existing server checks for ambiguous responses.

`./scripts/verify.sh` passed structure checks across 122 Dart files, formatting for 123 files, static analysis and all 92 unit/widget tests. This includes host-transfer authorization/recovery and participant removal tests. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 member directory readability

Moved the independently stateful live-notification preference sheet out of the directory screen and named the search, page, empty-state, member-row and row-action builders. Renamed the directory debounce, pagination and in-flight follow state for clarity.

`./scripts/verify.sh` passed structure checks across 123 Dart files, formatting for 124 files, static analysis and all 92 unit/widget tests. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 feature UI boundaries and shared components

Moved profile API actions and ambiguous account deletion recovery into the profile provider. Added feature action providers for social relationships, notification mutations and room activities; moved room details and discovery page loading behind feature providers; and injected room invitations into the sheet as a callback. Split the profile editor into a smart local-state sheet and a callback-driven form. Split account preferences into a callback-driven form, made stage actions callback-driven, extracted the host departure sheet and shared a participant tile between room rosters. Rewrote `docs/ARCHITECTURE.md` to document the implemented feature-first layout and component responsibilities.

Executed `PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh`: structure check passed across 132 Dart files; formatting check passed across 133 Dart files; `flutter analyze` reported no issues; `flutter test` passed all 92 tests. The word-chain widget-test wrapper now includes the `ProviderScope` used by the app. No emulator, physical-device or staging run was performed for this source-only refactor.

## 2026-12-12 profile matching details

Added server-backed interests, learning objectives and weekly availability to the owner profile model and edit contract. The editor uses a collapsed Material expansion, enforces the API caps, offers common weekly schedule presets, and fills the IANA timezone from a native platform channel when availability is set. Public profiles display these details; people and public profile views render localized explanation text from server match reason codes and never show the score. English, French and Arabic translations cover all options and reasons.

Audited `UpdateProfileRequest`, `UserProfileResponse`, `DiscoveredUserResponse`, `ProfileDetailsServiceImpl` and `MatchScorer` at user-service revision `30ec68f`. `test/profile_details_test.dart` covers old/new response parsing, replacement and timezone-clear patch payloads, localized match reasons, interest cap enforcement, preset scheduling and timezone submission. The editor widget test ran at 320 px in Arabic RTL, dark mode and 1.5× text. `./scripts/verify.sh` passed structure checks across 139 Dart files, formatting for 140 files, static analysis and all 99 unit/widget tests. `flutter build apk --no-pub --debug` succeeded; the existing `flutter_webrtc` Kotlin Gradle Plugin warning remains. `flutter devices` found only macOS and Chrome, not a physical iPhone, Pixel or emulator. `xcodebuild` and `simctl` were unavailable because only Command Line Tools are selected. `python3 scripts/check_release.py` correctly remains fail-closed at 0/102 staging-verified; six routes remain unintegrated, and this work did not use a deployed service or Auth0 tenant.

## 2026-12-12 Auth0 Native APK install

Built the debug APK with the user-provided Auth0 Native client ID and the existing staging audience and service origins, using a temporary mode-0600 config file outside the repository. `flutter build apk --no-pub --debug --dart-define-from-file=/tmp/sadafm-mobile-build-config.json` succeeded; the existing `flutter_webrtc` Kotlin Gradle Plugin warning remains. Installed the APK on the USB-connected Pixel 8a. `dumpsys package` reports version 0.6.0 (version code 6), and a device screenshot confirmed that the sign-in button is visible.

Tapping Sign in returned the app's generic request error. Android Auth0 logs reported `access_denied`. A read-only `/authorize` probe using the same Native client, callback and audience returned `invalid_request`: the client is not authorized to access resource server `https://api.jtalk.app`. The Auth0 API's User-Delegated Application Access must authorize SadaFM Mobile before login can complete. No credentials were entered and no authenticated session or backend journey was verified.

## 2026-12-12 native DPoP requests and local Android proxy

Enabled Auth0 Flutter SDK DPoP mode on the native client. The app now rejects non-DPoP credentials, creates a request-bound proof for each HTTP method/URL and each notification SSE connection, and clears the DPoP key at sign-out. Local HTTP is accepted only for an opted-in Android debug build using the loopback frontend proxy on port 4200; Gradle enables cleartext traffic only for that debug configuration. README and integration notes document the local services, proxy and `adb reverse` setup. The account journey now dismisses modal sheets with platform back and scrolls the Save control into view on device layouts.

`./scripts/verify.sh` passed structure checks across 142 Dart files, formatting for 143 files, static analysis and all 104 unit/widget tests. The focused DPoP API/SSE/origin tests passed as part of the full suite. `flutter test integration_test/account_journey_test.dart -d 41021JEKB13319` passed on the USB-connected Pixel 8a running Android 17 (API 37) with controlled auth and service responses. The debug APK built successfully, was installed and launched on the Pixel; Flutter still warns about the existing `flutter_webrtc` Kotlin Gradle Plugin compatibility. Local backend ports 8080/8081 were not listening, so no backend request was verified. No credentials were entered and no real Auth0 login was completed; the prior authorize probe still identifies the native client's missing API audience grant. `python3 scripts/check_release.py` remains fail-closed at 0/102 staging-verified operations.

## 2026-12-12 Material 3 Expressive design system

Implemented the Forest & Sand theme with official Material 3 Expressive button variants, the Material shape catalog, reduced-motion-aware animation tokens, and light, dark and high-contrast color schemes. Updated room discovery, the active-room return control, stage actions, activity choices, profile identity and achievement marks. Kept chat and settings visually calm. The production and fixture discovery screens now place room creation in the scrolling content so it does not cover a room action. Added shared profile identity UI, localized search and microphone labels, and theme, contrast, RTL, large-text and reduced-motion regression coverage. No new dependency or service/API change.

`PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed import/feature checks across 144 Dart files, formatting across 145 Dart files (zero changes), analysis with no findings, and all 109 unit/widget tests. Coverage includes 320 dp RTL at 1.7× text and reduced motion. `PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle flutter test --no-pub -d 41021JEKB13319 integration_test/account_journey_test.dart` passed on the USB-connected Pixel 8a running Android 17 (API 37), using controlled Auth0 and service responses. The final rerun required a test-harness settle after scrolling a settings switch into view; it did not use a real account or deployed backend.

Built and launched `lib/main_preview.dart` on the Pixel, then inspected room discovery and an active room at the device's 1080×2400 screen resolution. The preview uses clearly marked in-memory fixtures; it was removed after inspection. The first screen review exposed the floating create-room action covering the room join action, which was moved inline and verified again on device. The debug build still reports the existing `flutter_webrtc` Kotlin Gradle Plugin warning. No iPhone, real Auth0 sign-in, deployed service, staging behavior or accessibility certification was tested. The design pass does not promote release readiness.

## 2026-12-12 Android/iOS adaptive navigation and discovery

Added platform-aware bottom navigation while retaining the same indexed route branches: Android uses Material 3 `NavigationBar`, iOS uses Flutter-team `CupertinoTabBar`. Shared destructive confirmations now use `showAdaptiveDialog` and `AlertDialog.adaptive`; room discovery uses two columns at 600 dp available width and remains single-column on compact windows. Updated account deletion, room close, member blocking, notification-history removal, word-chain stop, room comment deletion and participant removal prompts. Added a public-type matcher in the word-chain test for the adaptive dialog subclass. Promoted the already-resolved Flutter-team `cupertino_ui` package to a direct dependency so the adaptive controls share the localization delegate used by `material_ui`.

`PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed structure checks across 145 Dart files, formatting for 146 files (zero changes), analysis with no findings, and all 114 unit/widget tests. Focused `test/platform_adaptation_test.dart` and `test/discovery_pagination_test.dart` passed all 10 tests, including Cupertino/Material selection, destructive confirmations and 800 dp two-column discovery.

`flutter test --no-pub -d 41021JEKB13319 integration_test/account_journey_test.dart` passed on the connected Pixel 8a (Android 17/API 37). This instrumented run used controlled auth/service responses and does not verify a real Auth0 session or deployed API. The generated APK/merged manifest reports target SDK 36 and min SDK 26, with app microphone/network permissions plus plugin-added network-state, biometric and legacy Bluetooth (max API 30) permissions; there is no foreground service or `POST_NOTIFICATIONS`. The Pixel is currently in gesture-navigation mode 2; three-button mode was not tested. Android build still emits the existing `flutter_webrtc` legacy KGP warning.

`python3 scripts/check_release.py` exited 1 as designed: 0/102 operations are staging-verified and six inventory operations remain unintegrated. The report/moderation API is not in the supplied inventory. Flutter detected no iPhone; `xcode-select -p` returned `/Library/Developer/CommandLineTools`, and `xcodebuild`/`simctl` are unavailable. iOS build, simulator, VoiceOver, audio routing and physical-device behavior were not verified.

## 2026-12-12 · User-controlled voice audio output

Added a localized LiveKit speaker/phone-earpiece toggle to the connected room toolbar. The stateful voice controller exposes platform availability and pending/error state through an injectable audio-output preference. The production adapter calls LiveKit `AudioManager.setSpeakerOutputPreferred` with `force: false`, so the SDK keeps wired and Bluetooth outputs at priority. Switching output does not request microphone permission or change mute state. Updated the design and platform readiness documents with those boundaries.

The focused suite verifies preference changes, unavailable-platform behavior, concurrent calls, separation from room errors, a 320 dp Arabic RTL dark toolbar at 1.7× text, and a 900 dp layout. `./scripts/verify.sh` passed import/feature checks across 147 Dart files, formatting across 148 files (zero changes), static analysis and all 121 unit/widget tests. `flutter build apk --no-pub --debug` succeeded; Flutter reports the existing `flutter_webrtc` legacy KGP warning.

No live room or deployed service was connected, so this slice does not include physical speaker, earpiece, wired/Bluetooth or interruption testing. iOS build and device checks remain unavailable because full Xcode is not installed on this host.

## 2026-12-12 · LiveKit initialization and contextual Bluetooth permission

Initialized LiveKit in both app entrypoints before `runApp`. Android requests Bluetooth permissions only after the user taps Join; denial does not block a muted room. Added localized denial, retry and app-settings recovery, including permission reconciliation when the app resumes. The Android source manifest declares LiveKit's network, audio-routing and Bluetooth permissions without requesting Bluetooth scanning or advertising.

`flutter test --no-pub test/room_bluetooth_permission_test.dart test/room_bluetooth_permission_notice_test.dart test/live_microphone_test.dart` passed all 21 focused tests. `PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed structure checks across 151 Dart files, formatting for 152 files (zero changes), analysis with no findings, and all 130 tests.

`PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle flutter build apk --no-pub --debug --verbose` did not complete. Gradle repeatedly stalled or received connection resets while downloading Android Gradle artifacts from Google's Maven repository; no current APK or merged manifest was produced. A prior APK and merged manifest predate this change. No live room, physical headset or iOS build/device was available, so platform audio routing remains unverified.

## 2026-12-12 · Navigation state restoration

Enabled Flutter restoration for both app routers with root, shell-page and per-tab navigator IDs. The selected tab and branch stacks can now be restored without serializing provider state; room routes do not restore an active LiveKit connection or microphone state.

`PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle flutter test --no-pub test/router_restoration_test.dart` passed. The test selects People and uses `tester.restartAndRestore()` to confirm the same tab returns. `PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed structure checks across 152 Dart files, formatting for 153 files (zero changes), analysis and all 131 tests. No OS process-termination or physical-device restoration check was performed; search text, scroll position and forms remain out of scope for this slice.

## 2026-12-12 · Discovery and People context restoration

Room discovery restores its search query and scroll offset after reloading its first page. The People directory restores its search text, sends the server query again, and restores the list offset after results arrive. Restoration waits for loaded content before applying scroll offsets; room membership, presence and directory results still come from their existing services.

`flutter test --no-pub --reporter compact test/discovery_pagination_test.dart test/member_presence_test.dart` passed all 13 focused tests. Targeted `flutter analyze --no-pub` reported no issues. `PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed structure checks across 152 Dart files, formatting for 153 files (zero changes), static analysis, and all 134 unit/widget tests. No OS process-termination, physical-device or staging test was run.

## 2026-12-12 · Production profile editor restoration

The account profile editor now opens through a restorable native bottom-sheet route. It restores unsaved name, bio and username fields plus interests, learning goals, availability and timezone. After recreation, the sheet reloads the current member profile as its server baseline and overlays the saved UI draft; a changed username is checked again before Save can become available. Nothing is written to the profile service until the user taps Save.

`flutter test --no-pub --reporter expanded test/profile_details_test.dart` passed all 8 tests, including open-sheet restoration, draft editing and Save submission. `PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed structure checks across 152 Dart files, formatting for 153 files (zero changes), static analysis, and all 134 unit/widget tests. No OS process-kill, physical-device or staging test was run.

## 2026-12-12 · Android compile SDK compatibility

Raised the app compile SDK to 37 after `permission_handler_android` reported that it requires API 37. The target SDK remains 36 and minimum remains 26. The merged manifest includes Bluetooth connect and excludes notification and microphone foreground-service permissions.

`PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle flutter build apk --no-pub --debug` succeeded and produced `build/app/outputs/flutter-apk/app-debug.apk`. `PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed structure checks across 152 Dart files, formatting for 153 files (zero changes), static analysis and all 134 unit/widget tests. No Android device was attached for installation or physical interaction. Flutter emitted the existing `flutter_webrtc` Kotlin Gradle Plugin warning. iOS build/device checks remain unavailable because full Xcode is not installed.

## 2026-12-13 · Ocean & Coral palette

Replaced the Forest & Sand theme with the approved teal, coral, lavender and cool-neutral roles. Used Flutter 3.50.3 `ColorScheme.fromSeed` with `DynamicSchemeVariant.fidelity`, normal contrast 0 and high-contrast 1, then pinned the supplied brand pairs, matching fixed roles, surface anchors, tint and inverse primary. Supporting surface-level, error, outline, inverse-surface and shadow/scrim roles remain generated. Removed semantic color mismatches in room discovery, language details, activities, profiles and chat. Android/iOS launch backgrounds now use the new light/dark surfaces. No package, API, backend or business-state changes.

The role tests verify the exact supplied core colors, generated fidelity roles, Flutter's deprecated background/surface compatibility pairs, all text pairs in light/dark/high-contrast themes and non-text outline/selected-indicator contrast. The minimum text contrast for the normal brand/fixed pairs is 5.20:1; all tested text pairs meet 4.5:1 and tested indicators meet 3:1.

`PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed structure checks across 152 Dart files, formatting across 153 files (zero changes), analysis with no findings, and all 136 unit/widget tests. The first run stopped at the LiveKit macOS FFI asset download timeout. I downloaded its published macOS arm64 release archive, verified it against the published SHA-256 file, and placed it in the local pub cache; no project dependency or source change was needed.

`PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle flutter build apk --no-pub --debug --target lib/main_preview.dart` succeeded with the existing `flutter_webrtc` Kotlin Gradle Plugin warning. Installed the APK on the saved Android API 35 emulator and captured discovery, profile, settings and Arabic large-text views. A separate worktree at the pre-change `026cc63` revision produced the Forest & Sand discovery baseline at the same 1080×2400 emulator size. See `harness/screenshots/` for the six captures. `flutter run -d emulator-5554` hit a Gradle repository-mode error, so the built APK was installed/launched through `adb` for visual review. The emulator is not a physical Pixel. No iPhone was attached; only Command Line Tools are selected instead of full Xcode, so iOS build/render verification was unavailable. The screenshot fixture is explicitly marked demo mode; no live service or account was used.

## 2026-12-13 · UI layout corrections

Placed the production active-room return control above bottom tabs on compact windows and in the content column beside the navigation rail on wide windows; detail routes retain the return control, while the active room route hides it. Corrected `PageBody` so wide layouts reach the documented 840 dp content cap, dismiss page keyboards on drag, and keep compact horizontal margins. Added vertical spacing when account preference choices wrap. No feature state, service contract or session lifecycle changed.

The account-journey widget test sets a controlled active room at 390×844 dp and checks that its return bar ends before the navigation bar begins; it then checks that the bar stays to the right of the navigation rail at 1000×800 dp. The design-system widget test checks the 840 dp wide-content cap; existing tests cover 320 dp Arabic RTL with 1.7× text and tab navigation. `PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle ./scripts/verify.sh` passed structure checks across 152 Dart files, formatting for 153 files (zero changes), analysis with no findings, and all 137 unit/widget tests.

`PATH=/Users/m.el-kabli/Library/Caches/sadafm/flutter-3.50.3/bin:$PATH GRADLE_USER_HOME=/Users/m.el-kabli/Library/Caches/sadafm/gradle flutter build apk --no-pub --debug --target lib/main.dart` succeeded with the existing `flutter_webrtc` Kotlin Gradle Plugin warning. The Android API 35 emulator is available, but this build has no Auth0 configuration, so its live route stops at the sign-in setup state; signed-in layout was verified with the controlled account-journey widget test. No physical Pixel/iPhone or full Xcode was available for this pass.

Rebuilt `lib/main_preview.dart` from the layout-fix revision with Flutter 3.50.3 and installed it on the Android API 35 ARM64 emulator. Captured the discovery list, demo room, compact return bar, profile, account settings and wide profile/settings views in `harness/screenshots/ui-layout-*.png`. The wide profile capture uses a 2700×1800 emulator viewport at 420 dpi (about 1028×686 dp), showing the navigation rail and 840 dp content cap. Reviewed each capture at full resolution; the settings controls wrap cleanly at phone width, and the active-room demo dock sits between the content area and bottom navigation. These are demo-mode visuals with no live Auth0 account or server data; no physical device or iOS capture was available.
