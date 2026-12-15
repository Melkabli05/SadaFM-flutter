# Phase 02 — rooms

Status: Live service and LiveKit flows are implemented with local regression coverage; staging, real room audio, background and physical-device verification remain.

## Objective
Integrate existing room API and LiveKit; preserve one app-scoped session, microphone and reconnect.

## Scope and dependencies
Read AGENTS.md, GOALS.md, docs/INTEGRATION.md and current feature files. Confirm prerequisites from phase 01 and relevant existing backend contracts.

## Non-goals
No custom audio engine.

## Approval gate
Present exact scope, contract evidence, dependencies and unresolved decisions before implementation.

## Verification
Write or identify failing regression checks, implement minimal change, refactor only if needed. Run `./scripts/verify.sh` and focused checks: Physical-device background audio, permission and interruption tests.

## Acceptance and handoff
Objective demonstrably met, no regressions, accessibility and privacy reviewed where relevant. Record actual command results and limitations in build-log.md; stop before next phase.

## Contract acceptance
Use docs/API_COVERAGE.csv for the relevant operations, docs/REALTIME.md for channel ownership, and docs/FEATURE_ACCEPTANCE.md for UI and failure requirements. Obtain missing DTOs/configuration before implementing; record per-operation evidence. Private chat remains blocked pending a separate approved contract.

## 2026-12-13 Rooms slice
Production discovery uses the same selected-language filter for keyset pages and its SSE subscription. It offers verified language defaults, an all-language picker, local search over loaded records, responsive lazy cards with server-backed speaker previews, empty-state broadening, and stale-request protection. The active room has an adaptive participant stage, listener-accessible paginated audience, keyboard-aware persistent comment composer with retry-safe drafts, profile-load recovery and confirmed room switching with host successor selection.

`./scripts/verify.sh` passed for 156 Dart files, formatting across 157 files, static analysis and 144 tests. Android debug build and API 35 AVD widget captures succeeded. The discovery capture shows the active-room return entry once and a separate room card. Captures use fixture providers and a connected-state fake, so they do not verify service responses or audio. Staging remains 0/102 and physical Android/iOS audio checks are still blocked. See the 2026-12-13 entry in `harness/build-log.md` for exact command output and screenshots.

## 2026-12-14 Rooms mobile-web alignment

Separated the authenticated discovery route into a provider/restoration-owning screen and a callback-driven `LiveDiscoveryView`. The room card now follows the web page's content order, exposes host and speaker profile navigation, and labels its action **View room** because opening the detail route does not join. Removed the discovery page's duplicate active-room return tile; the navigation shell remains the single persistent owner. Added localized audio-only and view-room labels for English, French and Arabic. No API, membership, audio or server state changed.

`dart format` and `flutter analyze --no-pub` passed. `python3 scripts/check_structure.py` passed across 157 Dart files, and `git diff --check` passed. Widget/integration tests were not run for this edit. The in-app browser host was unavailable, so no post-change screenshot or physical-device interaction was captured. Existing screenshots predate this edit and are not evidence of its rendering.

## 2026-12-14 Rooms discovery reference alignment

Reworked the production mobile discovery page to follow the provided Angular mobile reference: a daily localized conversation prompt, inline Happening now/Audio only heading, preferred-language chip, native More-language sheet and a language-specific empty state. Search is opened from the heading to reduce initial clutter while preserving the loaded-room query and restoration behavior. The prompt action pre-fills the existing room form with the daily topic and selected practice language; the existing server create call remains authoritative. The plus action stays a native floating button and is hidden when a voice session is active or starting.

`DailyConversationPrompt` ports the Angular deterministic English/French/Arabic prompt catalog and uses English fallback content for other exchange languages. No endpoint, dependency, room authorization, realtime feed or service response changed. The new room form parameters remain editable and include an initial language even when it came from the language picker.

`test/discovery_pagination_test.dart` now verifies the compact search, language-specific empty state, prefilled room title/language and a 320 dp Arabic RTL screen at 1.7× text. `test/daily_conversation_prompt_test.dart` checks date selection, language fallback and translation. Exact command outcomes are recorded in `harness/build-log.md`. iOS physical rendering is blocked on this host because Flutter reports no connected iPhone and the full Xcode/CocoaPods toolchain is missing.

## 2026-12-14 Active room mobile-web alignment

Moved the room title into the native app bar and replaced the large teal summary card with compact, wrapping language, participant-count and optional topic context. The first visible room content now gives more space to the speaker stage, closer to the Angular mobile room's toolbar and stage order. Extracted `RoomContextHeader` as a data-in/callback-free feature view. The existing app-scoped LiveKit session, room actions, permissions, activity state and backend contracts are unchanged.

`test/room_switch_test.dart` checks the room title, language, participant count and topic while preserving the existing host leave-and-switch flow. `test/room_context_header_test.dart` covers a 320 dp Arabic RTL screen at 1.7× text. Flutter 3.50.3 verification results and current device availability are recorded in `harness/build-log.md`; no fresh device screenshot was available because Flutter listed only macOS and Chrome.

## 2026-12-14 · Fresh Android room captures

Captured the current discovery empty state and active room at Android API 35. The images use the production `LiveDiscoveryView` and `LiveRoomScreen` with in-memory fixture providers; they show layout and content only, not service connectivity or LiveKit audio. See [rooms-discovery-api35-current-fixture.png](../screenshots/rooms-discovery-api35-current-fixture.png) and [rooms-active-api35-current-fixture.png](../screenshots/rooms-active-api35-current-fixture.png). The connected Pixel 8a remains at the Auth0 sign-in gate after a physical authorization attempt returned `access_denied`; it was not possible to reach an authenticated room on that device.

## 2026-12-14 Rooms discovery direct-join alignment

Compared the Angular `main` Rooms page and card behavior at `SadaFM-frontend` commit `3787c44f6c963b55b4597fa6340fec4e137cb5ca` with the Flutter discovery API, realtime provider, view and route. The mapping for this batch is the mobile page's prompt/header/language chips/room groups/card actions into native Flutter cards, `ChoiceChip`s, a language bottom sheet and the existing four-tab shell. The route retains app-scoped LiveKit ownership and joins muted; the shell owns room creation and active-room return. No backend endpoint, DTO, realtime event or authorization rule changed.

The production Rooms page now requests one language-scoped first page of 100 rooms, listens to the existing language-scoped discovery SSE feed, restores language and scroll state, groups learning-language rooms under **For you**, and keeps the remaining server results under **More happening now**. Cards support direct **Join**, **Return** to the active room, and **Try again** when live status is unknown. The `/room/:id` route starts its existing muted connection on entry; switching away from another active room retains the explicit leave-and-switch flow. Card overflow supports screen-local pinning and **Not interested** with Undo. The contextual banner offers a learning-language room when one is available, otherwise the deterministic daily prompt. The mobile shell create action uses the existing native room form.

## 2026-12-14 Native create-room form

The Rooms shell, discovery prompt and empty-state recovery use one native `CreateRoomSheet`. It presents profile/context language chips and a shared searchable language picker; reuses `DailyConversationPrompt` for interest/objective-aware topic suggestions; preserves editable banner title/language context; rotates suggestions only on request; and retains the form after request failures. It respects the existing app-scoped `LiveVoice` session, active-room handling, server title limit and muted host join. No new dependency or API contract was added.

The verified `POST /api/v1/voice-rooms` contract supports `title`, `targetLanguage` and `nativeLanguage` only. Visibility and initial activity are omitted because this endpoint does not support them; stage defaults remain server-owned. A microphone is not published by submitting the form.

Automated coverage exercises prefill without autofocus, suggested-topic replacement, API language selection and submission, title validation, retry retention, existing-room return, duplicate-submit prevention, keyboard insets, 320 dp Arabic RTL at enlarged text and tap-target/contrast guidelines. Android API 35 fixture captures show the form opened from the production discovery prompt and the shared language picker; see the latest `build-log.md` entry. The captures use controlled profile/API providers and are visual evidence only, not service, Auth0, LiveKit/audio or iOS device verification.

Followed-host recommendations and completed-session recaps are not represented as production states in this Flutter slice because no authoritative state for them is wired into the current discovery view. Pin and hide are transient screen state, not backend preferences. The active-room presentation itself remains a separate next slice; only route auto-join was included so direct Join has the correct outcome.

Focused outcomes and complete `./scripts/verify.sh` result are recorded in the matching 2026-12-14 `harness/build-log.md` entry. Device screenshots must be identified as fixture captures unless they come from a real authenticated service session. The Pixel 8a currently remains at the Auth0 sign-in gate after `access_denied`; that is not evidence of room rendering or service connectivity.

## 2026-12-14 Complete native discovery pass

The latest Rooms pass supersedes the earlier first-page-of-100 description and **Try again** action claim above: production discovery now requests 20 rooms at a time and loads subsequent pages from the paired server cursor. It also removes the repeated Live badge and redundant prompt language line, and places the creation FAB in the application shell's reserved navigation area so it does not cover card actions. On phone widths the FAB is a compact, tooltip-labeled plus action beside the four destinations; at wider widths it uses the extended label, and the navigation rail owns the action on expanded windows. It hides during an active or starting voice session. If SSE availability is uncertain, the card says so and Join remains available; the server-authorized join route validates room access and remains muted and app-scoped.

Verified with the complete repository script (171 Dart files, formatting unchanged, analysis clean, all 177 unit/widget tests passing) and a successful Android debug APK build. Fresh API 35 fixture captures show discovery and the native create sheet: [rooms-discovery-native-api35-fixture.png](../screenshots/rooms-discovery-native-api35-fixture.png) and [rooms-create-sheet-api35-fixture.png](../screenshots/rooms-create-sheet-api35-fixture.png), both 1080×2400 at 420 dpi. These use controlled local API/profile fixtures and do not verify Auth0, service deployment or voice audio. No physical Android or iOS screenshot was taken. Following, complete room search and activity metadata remain unavailable in current authoritative room-discovery contracts.

## 2026-12-15 Complete native room creation

Compared Angular `origin/main` (`SadaFM-frontend` commit `3787c44f6c963b55b4597fa6340fec4e137cb5ca`) `RoomLauncher` and `StartRoomDialog` with Flutter's `CreateRoomSheet`, then checked `CreateVoiceRoomRequest` in `SadaFM-live-communication-service`. The mobile form now preserves both independent exchange roles: `targetLanguage` is the practice language and `nativeLanguage` is the speaker language. Swap updates both without changing the editable title. A discovery starter only becomes the title after the user chooses **Use as room title**; it remains separate from the optional, editable room `topic`. Collapsible settings expose topic and host-inclusive stage seats from 2–12, defaulting to **Just chatting** and 8. `POST /api/v1/voice-rooms` sends the supported five fields with the API's title (80) and topic (255) limits. Visibility and initial activity are not added.

The shared `LanguagePicker` now serves discovery filters, room creation and Profile's Add language flow. It opens as a phone route or constrained wide-window dialog, keeps the caller's draft mounted, returns after a single selection and supports localized/native-name, alias, code, accent-folded and Arabic-diacritic search. The 115-language list displays the same country-flag mapping as Angular `main` through the `flag` package's SVG widgets, without a gray tile behind each flag. Flags are decorative and the spoken label remains the language name. Profile Add language supplies an allowed-code list so existing native and learning languages cannot be added twice. The recent section is omitted because no recent-language preference exists. Language selection does not submit a room or start audio.

`./scripts/verify.sh` passed local structure checks across 177 Dart files, formatting across 178 files with no changes, static analysis with no findings, and all 194 tests. The account-journey test also passed independently after updating its language selection to use the shared searchable picker. Coverage includes atomic language swap, prompt/title separation, language search/locales, phone/tablet picker presentation, profile language addition, room DTO fields and limits, retry retention, active-room recovery, duplicate submission, keyboard insets, 320 dp Arabic RTL at 1.7× text and accessibility tap/contrast guidelines.

Captured the production Rooms discovery entry, Create Room sheet, expanded topic/seats settings and practice-language picker on the API 35 AVD. See [discovery](../screenshots/create-room-discovery-api35-fixture.png), [form](../screenshots/create-room-api35-fixture.png), [expanded settings](../screenshots/create-room-settings-api35-fixture.png) and [language picker](../screenshots/create-room-language-picker-api35-fixture.png), all 1080×2400 at 420 dpi. `flutter run --no-pub --debug -d emulator-5554 --target lib/main_create_room_fixture.dart` built and launched the fixture successfully; its temporary source was removed after capture. These screens use in-memory profile, feed and API fixtures. They do not prove authentication, deployed API behavior, successful room creation, LiveKit/audio or physical-device accessibility. iOS and the USB Pixel 8a were not used for these captures.

After removing the temporary fixture source, `flutter build apk --no-pub --debug --target lib/main.dart` also succeeded. The existing `flutter_webrtc` Kotlin Gradle Plugin compatibility warning remains.

Captured the shared picker with French, Arabic and English flags on the Android API 35 AVD: [language-picker flags](../screenshots/language-picker-flags-api35-fixture.png), 1080×2400 at 420 dpi. The direct picker fixture used an in-memory selection and did not verify authentication or service behavior.

## 2026-12-15 Native active-room redesign

Mapped the provided room architecture to the existing Flutter screen: app-bar room status and minimize action; compact room context; LiveKit-backed adaptive speaker stage; compact horizontal audience preview with the existing paginated participant sheet; collapsible server-backed activity; room comments; and a persistent keyboard-aware composer and role-aware controls. Tapping a speaker or listener opens a native participant quick sheet with the existing public profile route and role-gated server actions. Comments use compact author/avatar rows, suppress repeated author details for consecutive messages, and retain server-backed reactions and moderation. The secondary room reaction picker is now a labeled 48 dp tonal icon button. The active voice controller remains app-scoped; minimizing returns to the previous route without leaving the room. No endpoint, DTO, dependency, permission rule, event or server-owned activity behavior changed.

The current room snapshot carries only the practice/target language. No second speaker-language role is displayed in the active room because that value is not available in its verified joined-room contract. The paginated audience route has no server-search parameter, so the participant sheet does not claim to search all listeners. The room body remains one scrollable content region under the fixed comment/participation footer; the footer moves above keyboard insets. Expanded windows retain the existing side-by-side stage and conversation composition.

`./scripts/verify.sh` passed local structure checks across 180 Dart files, formatting across 181 files with zero changes, static analysis with no findings, and all 198 unit/widget tests. Coverage includes speaker occupancy and speaking semantics, participant quick profiles, paginated audience and moderation, active activity collapse/state retention, the minimization/session invariant, room reactions, Arabic RTL, narrow text-scaled layouts, and existing room/LiveKit flows. `git diff --check` passed.

The production debug app was rebuilt and launched with `flutter run --no-pub --debug -d emulator-5554 --target lib/main.dart --dart-define-from-file=/tmp/sadafm-mobile-flags-dev-config.json`. The API 35 emulator is 1080×2400 at 420 dpi; the process remains open with hot reload. [Active room stage and controls](../screenshots/active-room-native-api35-fixture.png) and [comments and fixed composer](../screenshots/active-room-comments-native-api35-fixture.png) were captured from the temporary `main_active_room_fixture.dart`, which was deleted after capture. Those two images use local mock profile, room and voice state and are visual evidence only; they do not prove authentication, service connectivity, LiveKit/audio or moderation against staging. The real `main.dart` debug app is left at its sign-in screen in [main-sign-in-api35-room-redesign.png](../screenshots/main-sign-in-api35-room-redesign.png); no credentials were entered. Android app rendering and build were checked, but iOS and physical-device behavior were not tested.

## Active room contextual focus

The connected room keeps Conversation, Activity and Comments as local presentation states inside the same route. Conversation shows the full stage, audience preview and recent comments; Activity compacts the stage and expands the current server activity; Comments compacts the stage, collapses activity and shows the full comment feed. A keyboard compacts stage/comment context while preserving the chosen focus, voice session and draft. Focus changes make no API calls and do not change room membership or server-owned activity state. The room shell passes keyboard visibility into the body because Scaffold removes view insets from its body subtree. Automated coverage verifies focus retention, comment preview/full behavior, keyboard adaptation, activity expansion, stage expansion, draft retention and zero additional requests.

Fresh Android API 35 captures at 1080×2400/420 dpi show [Conversation focus](../screenshots/active-room-conversation-focus-api35-fixture.png), [Activity focus](../screenshots/active-room-activity-focus-api35-fixture.png) and [Comments focus](../screenshots/active-room-comments-focus-api35-fixture.png). These were rendered from the temporary `main_active_room_fixture.dart` using local mock profile, room and voice data; they are visual review only and do not verify deployed services, Auth0, real LiveKit audio, backend moderation or iOS. The fixture source was removed after capture. A keyboard-inset widget test exposed and now covers the Scaffold inset boundary; Android screenshots were recaptured after hot reload.

## 2026-12-15 · Comments experience

Refined room comments into a compact continuous feed with grouped author identity, correction-specific lavender treatment, reaction and permission-aware action sheets, and a shared compact/expanded renderer. Conversation and Activity use focus-specific recent-message limits; Comments keeps a bounded lazy list at the latest message, preserves older reading position, and shows a new-comments shortcut. The fixed composer retains text, reply and mention state by room. Text-send failures refresh the authoritative snapshot and clear the draft only when the server confirms the comment, including an accepted comment whose HTTP response was lost.

Implemented service-backed text, correction, GIF, reply, mention, reaction, copy, translation, pin, mute and delete flows only where the current voice-service contract supports them. GIF search is optional and reads a build-time `KLIPY_API_KEY`; query results are debounced and restricted to safe HTTPS KLIPY renditions. No report action is shown because no report operation exists. The backend currently limits comment snapshots to the latest 50 without an older cursor, and its translation operation returns `UNAVAILABLE`; these constraints are visible rather than simulated. No dependency, service route, event type or permission rule changed.

Added DTO/parser and GIF-search contract tests, plus composer tests for mention offsets, lost-response reconciliation, retry retention and expanded-feed position. The updated focus test also verifies the one-message Activity preview. Exact full-suite results are in the matching `build-log.md` entry. Android API 35 fixture captures at 1080×2400/420 dpi show [Conversation](../screenshots/comments-experience-conversation-api35-fixture.png), [Activity](../screenshots/comments-experience-activity-api35-fixture.png) and [expanded Comments](../screenshots/comments-experience-expanded-api35-fixture.png). They use in-memory room/profile/comment data and verify rendering only, not Auth0, the deployed service, LiveKit audio, moderation authorization or iOS. The temporary fixture entrypoint was removed.
