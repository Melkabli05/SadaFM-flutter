# SadaFM Mobile Design System

This document is the design reference for the native Flutter app. It describes the system currently implemented and marks the Expressive patterns Flutter does not provide yet. Read it before changing app UI.

## Product intent

SadaFM helps people find and join voice conversations, practise languages and form social connections. The mobile app should keep the next useful action close to the conversation and make the room, its people and their language the focus.

The system follows five Material 3 Expressive techniques:

- **Color** gives actions and states semantic roles.
- **Shape** distinguishes the voice session, identity and achievements.
- **Size** gives microphone and participation actions greater prominence.
- **Motion** makes state changes legible and yields to reduced-motion settings.
- **Containment** groups related information with tonal surfaces and spacing.

These are design hypotheses for SadaFM. The Google studies report faster discovery and stronger preference for some tested expressive designs, but SadaFM has not run a comparative usability study. Do not promise a measured usability improvement without SadaFM evidence.

## Brand and themes

Ocean & Coral is the mobile identity: deep teal for communication, coral for social energy, lavender for learning and creative moments, and cool neutral surfaces for everyday content. Keep the existing SadaFM mark. System appearance is the default; account preferences can select system, light or dark mode. `MaterialApp` also supplies high-contrast light and dark themes.

`ColorScheme.fromSeed` generates the supporting Material roles with the teal brand seed, `DynamicSchemeVariant.fidelity` and `contrastLevel` 0 for normal appearance or 1 for high contrast. Flutter 3.50.3's generated fidelity roles were inspected before brand overrides: the teal seed generated a warm orange tertiary and teal secondary, so SadaFM pins the supplied primary, coral secondary and lavender tertiary pairs. The specified base surface roles and `surfaceTint` are also pinned. Fixed roles use the same three approved brand hues, and `inversePrimary` uses the other brightness's brand primary. Remaining surface levels, error, outline, inverse-surface, shadow and scrim roles come from the complete generated `ColorScheme`; do not construct partial schemes or add raw feature palettes.

| Role | Light | Dark |
|---|---|---|
| Primary / on primary | `#006A70` / `#FFFFFF` | `#78D5DA` / `#00363A` |
| Primary container / on container | `#B9EFF0` / `#00363A` | `#004F55` / `#B9EFF0` |
| Secondary / on secondary | `#A14C38` / `#FFFFFF` | `#FFB4A3` / `#5B2117` |
| Secondary container / on container | `#FFDBD1` / `#612719` | `#76382A` / `#FFDBD1` |
| Tertiary / on tertiary | `#65558F` / `#FFFFFF` | `#CDBDFA` / `#34255C` |
| Tertiary container / on container | `#E8DDFF` / `#34255C` | `#4D3D74` / `#E8DDFF` |
| Error / on error | `#BA1A1A` / `#FFFFFF` | `#FFB4AB` / `#690005` |
| Error container / on container | `#FFDAD6` / `#93000A` | `#93000A` / `#FFDAD6` |
| Surface / on surface | `#F5FAFA` / `#192324` | `#101819` / `#E1EBEA` |
| Surface dim / bright | `#D7DBDA` / `#F7FAFA` | `#101414` / `#363A3A` |
| Surface container lowest / low | `#FFFFFF` / `#F1F4F4` | `#0B0F0F` / `#181C1D` |
| Surface container / high / highest | `#E7F0F0` / `#E6E9E9` / `#E0E3E3` | `#202C2D` / `#272B2B` / `#313536` |
| Surface variant (Flutter compatibility role) | `#DAE5E5` | `#3E4949` |
| On surface variant | `#465A5C` | `#BACBCD` |
| Outline / outline variant | `#6F797A` / `#BEC8C9` | `#889393` / `#3E4949` |
| Inverse surface / on inverse surface | `#2D3131` / `#EEF1F1` | `#E0E3E3` / `#2D3131` |
| Inverse primary | `#78D5DA` | `#006A70` |
| Primary fixed / dim | `#B9EFF0` / `#78D5DA` | `#B9EFF0` / `#78D5DA` |
| On primary fixed / variant | `#00363A` / `#004F55` | `#00363A` / `#004F55` |
| Secondary fixed / dim | `#FFDBD1` / `#FFB4A3` | `#FFDBD1` / `#FFB4A3` |
| On secondary fixed / variant | `#5B2117` / `#76382A` | `#5B2117` / `#76382A` |
| Tertiary fixed / dim | `#E8DDFF` / `#CDBDFA` | `#E8DDFF` / `#CDBDFA` |
| On tertiary fixed / variant | `#34255C` / `#4D3D74` | `#34255C` / `#4D3D74` |
| Surface tint | `#006A70` | `#78D5DA` |
| Background / on background (deprecated compatibility roles) | `#F7FAFA` / `#181C1D` | `#101414` / `#E0E3E3` |
| Scrim / shadow | `#000000` / `#000000` | `#000000` / `#000000` |

High-contrast themes keep the specified brand pairs and generate the supporting roles at contrast level 1. Flutter retains deprecated `background`, `onBackground` and `surfaceVariant` compatibility roles; current layouts use `surface` and `surfaceContainer*`, while the legacy foreground/background pairs are also contrast-checked. Automated checks cover all text-role pairs, fixed roles and the primary selected indicator; the current core text pairs exceed 4.5:1 and key outlines/indicators exceed 3:1. Use a label or icon with color whenever color describes microphone, connection, permission or selection state.

Use teal for communication actions, navigation, microphone controls and selected states. Aqua containers identify spoken-language and participation information. Coral identifies conversation starters and social activities; lavender identifies learning-language and creative activities. Messaging, profiles, settings and general content use neutral surfaces. Destructive actions and critical errors use the generated error roles.

## Typography

Use the Material 2021 `TextTheme` and semantic styles (`display`, `headline`, `title`, `body`, `label`). SadaFM adjusts headline weight, tracking and body line height centrally in `lib/design_system/theme.dart`. Keep supporting information in body or label styles. Do not hardcode text size or font family in feature UI.

No font asset or font dependency is bundled. The app uses Material/platform font fallback, including platform Arabic shaping. Check real Arabic text and large text before changing fonts. Preserve user text scaling and allow important names and titles to wrap.

## Spacing and shapes

Use the 4 dp spacing rhythm in `Space`: 4, 8, 12, 16, 20, 24, 32, 40 and 48 dp. Page margins are 16 dp on compact windows and 20 dp on regular phone widths; content is capped at 840 dp on wide windows. Controls keep at least 48 dp targets.

Use `SadaShapes` by purpose:

| Token | Use |
|---|---|
| `extraSmall`, `small`, `medium`, `large` | Compact groups and controls |
| `extraLarge`, `extraExtraLarge`, `surface` | Cards, forms and focused surfaces |
| `pill` | Search, chips and capsule actions |
| `expressiveSurface` | Active-room and identity hero surfaces that need a clear visual anchor |
| `voiceGlyph` | Voice and activity marks |
| `badge` | Unlocked achievement marks |
| `sheet` | Native modal sheet top corners |

Use standard circles for people, neutral shapes for chat and settings, and expressive shapes only where they communicate the feature. Avoid borders and nested cards when tonal surfaces or spacing are enough.

### Main app navigation

The production shell groups Rooms, People, Alerts and Profile inside one stationary navigation capsule. The router owns selection and restores branches; only the selected tab reveals a label in the compact layout. Layout measures the localized labels and preserves 48 dp targets; narrow or large-text layouts show all labels and place the independent 56 dp Create action above them. Expanded widths use the existing rail. Selection uses SadaMotion's bounded curve, with immediate geometry at reduced motion. Create is not a destination and does not leave an active room until the user confirms. Keep the mini-player separate from this navigation and from the full room's action toolbar.

### Voice-room action toolbar

Use one floating Material capsule for participation, reactions, activities and More. The separate Leave control uses the error-container pair without changing the departure flow. Keep the 56 dp participation/Leave targets and 48 dp secondary targets fixed as media state changes; the capsule is 64 dp at ordinary insets and removes its vertical padding while typing. Use SadaShapes and SadaMotion for the confirmed mic/raised-hand transition. The toolbar is an action surface, not app navigation, and never auto-hides while reading comments. Secondary audio and moderation actions live in a native contextual sheet.

## Motion

The official Expressive button variants supply their Material interaction feedback. `SadaMotion` defines one shared timing scale: instant (0 ms), fast (100 ms), standard (200 ms), emphasized (300 ms) and extended (450 ms). Local transitions use `spatialCurve` for position and size changes or `effectsCurve` for color and icon changes. Each duration passes through `SadaMotion.duration`, which respects Android's remove-animations and iOS Reduce Motion settings. Navigation, sheets and dialogs keep Flutter's native platform transitions. Material's new spring-token system is currently marked unavailable for Flutter, so the app does not copy Compose values or guess custom spring parameters. Do not animate audio, progress or game outcomes from guesses; render authoritative server state.

Live-room listeners and speakers can explicitly switch between speaker and phone earpiece using LiveKit's audio manager. Never force the speaker over a wired or Bluetooth route, auto-change output after a route event, or connect output choice to microphone consent. On Android, request the nearby-device permission only after the user chooses to join a room. If they decline, continue audio through the phone and offer a retry or settings path. A route change must not unmute the participant.

## Flutter compatibility

The project uses Flutter 3.50.3 and Flutter team's `material_ui` 1.13.0, already present in `pubspec.yaml` and the lockfile. The package is the official Flutter Material library.

| Capability | Current implementation |
|---|---|
| Expressive `FilledButton` and tonal variants | Enabled in the app theme |
| Expressive `OutlinedButton`, `ElevatedButton` and `IconButton` variants | Enabled in the app theme |
| Expressive selectable icon-button states | Use native `isSelected`/`selectedIcon` where that interaction is genuinely a toggle |
| Material shape catalog and morphable `MaterialShapeBorder` | Used for the voice mark and achievements; otherwise prefer standard shapes |
| Material Expressive physics-based spring system | Marked unavailable for Flutter in the official Material motion documentation; use supported Flutter transitions and built-in component feedback |
| Search, segmented selection, navigation, sheets, dialogs, chips, progress and forms | Use native `material_ui` widgets and standard component theming |
| Expressive button groups, split buttons and expressive toolbars | No matching stable component is used in this app; use simple native actions and standard selection/menu patterns |

The current Flutter package has partial Expressive support; setting `useMaterial3: true` alone is not full M3 Expressive. Do not add a separate Expressive library to imitate missing components. Reassess the compatibility table when the locked Flutter package changes.

## Feature direction

| Feature | Treatment |
|---|---|
| Authentication and onboarding | Focused, welcoming identity; short native forms; explain private profile fields |
| Room discovery | A contextual conversation prompt, preferred languages, live rooms and direct Join; keep the active voice session available |
| Voice rooms | Keep the room title in the native app bar, with compact language, attendance and topic context; prioritize actual speakers and audience, with fixed permission-aware stage actions and native sheets for details and host actions |
| Engagements | Coral for social activities and lavender for creative activities, with clear server-owned prompt/result state and a compact native launcher |
| People and profiles | Tonal server-backed match cards, calm Explore and connection rows, an account profile overview backed by profile and social data, and no local match score |
| Achievements | Distinctive server-backed progress summary, practice metrics, category filters and badge progress; render server-owned totals without local scoring |
| Private messages | Calm preview treatment; remain out of production navigation until a private-message contract exists |
| Notifications | Quiet server-backed inbox with All, Unread, Rooms and Social filters, cursor paging and empty-state actions |
| Settings | Restrained forms and native switches; theme/language selections reflect saved preferences |

## Rooms discovery and participation

Rooms discovery uses a pinned native app bar, the live/audio heading, preferred-language chips, and lazy room groups. Browseable rooms come first. When a loaded directory has no visible rooms and the user can start one, a reviewed local topic is chosen by day and can be changed manually or dismissed for that day within the restored discovery session. Profile interest and learning-objective codes select matching topic categories when those preferences exist. Prompts are localized in English, French and Arabic, with English topic text for other exchange languages. Starting from the prompt opens the existing native room form with the topic and language prefilled; both remain editable. A room card shows server title, language, participant count and host. Its named Join action uses the existing authorized, muted route. Pull-to-refresh retains the current feed on request failure. On success it starts a fresh REST page and reconnects to the language-scoped discovery feed for a new snapshot.

The navigation shell owns the **Start a room** action beside phone navigation and in the navigation rail on wider windows; it hides that action while a voice session is active or starting so it never covers room cards. The Rooms prompt and quiet-state recovery still open the same editable room form. The shell also owns the persistent active-room return bar and only exposes a microphone control when the connected participant may publish. Discovery has no verified global search endpoint, complete Following room dataset or activity field in its room-list DTO, so those states are not presented as if authoritative. Pin and hide remain reversible, screen-local preferences.

The first learning language is the default; users can switch to All or choose another language in a native sheet. Discovery requests 20 rooms per language-scoped page and appends paired-cursor pages as the user approaches the end of the feed. The same language scopes the existing discovery SSE subscription. Refresh keeps loaded rows visible on failure, and language, scroll position and manual prompt rotation restore with the screen. An empty language result names the selected language and offers an All languages action. Loading, retry and live-status uncertainty stay visible. The searchable language sheet applies one verified server language at a time; the short language row stays visible under the app bar while browsing. The separate “Search loaded rooms” field filters titles, topics, hosts and languages in the current loaded directory only; it neither claims global results nor requests additional pages while typing. Query, mode and scroll position restore with the screen.

**All rooms** shows preferred rooms first and other loaded rooms below. **For you** narrows the feed to explicit learning languages; it is not a backend or social recommendation mode. Cards lead with the server title, then language and attendance. A distinct optional topic follows; the host and Join/Return share a row where they fit and stack at narrow widths or large text. The existing directional expressive surface and semantic color roles distinguish the card without decorative badges. They do not repeat a **Live** badge on an already-live feed or invent activity tags, people, follow state or recommendations. A scrolling feed holds its current card slots until scrolling settles; an ended card becomes unavailable immediately, and new cards wait for the next settled view. Outside active scrolling the feed preserves server order except for a temporary, screen-local pin choice; **Not interested** hides a room for the current screen state and offers Undo. Cards use two columns only when available content width reaches 600 dp.

Cards offer **Join** or **Return** according to the room/session state. When live-feed availability is uncertain, the card labels that uncertainty while Join remains available for the server-authorized route to validate. Joining starts the app-scoped voice connection muted; a different active room still requires the existing leave-and-switch flow. The card menu opens a native sheet for the known host and speakers, with links to their public profiles. The navigation shell owns the persistent active-room return control; the discovery feed does not repeat it.

The active-room header keeps the title and connection state in the app bar and wraps language, participant count and optional topic in a compact neutral layout. The local **Conversation**, **Activity** and **Comments** focus selector changes only presentation; realtime messages, activity events and speaking changes never change the selected focus. Conversation shows an adaptive speaker preview (up to two rows and eight speakers) and audience preview above a flexible, scrollable comments pane. A height budget reserves readable comment space rather than assigning fixed screen proportions. Small panes compact the stage and make the audience accessible through its sheet. The explicit See all speakers action reveals the rest without changing backend capacity or reordering speakers. Speaker tiles expose one named accessible action with the current microphone and speaking state. An active activity enters Conversation as a compact strip; it never changes focus automatically. Opening it explicitly switches only the local presentation to Activity, with a compact stage and space for the full, server-owned game. A visible return action and the existing tabs collapse the experience locally. Keep a simple poll inline when space permits, and use the explicit Activity view when needed. The picker presents eligible types, with an editable room-topic shortcut for Hot Seat; it does not invent ready-made packs, starter answers, or new server types. Comments keeps the stage compact, collapses activity and gives the feed more room. Showing the full stage is an explicit action. Opening the comment keyboard prioritizes the scrollable feed, preserves the selected focus and draft, and hides optional activity and audience surfaces. Editing an activity field keeps the game open instead of collapsing it on keyboard appearance; the screen shell supplies keyboard state because `Scaffold` removes view insets from its body. The room content scrolls behind fixed participation controls and a composer that moves above the keyboard, hides secondary reactions while focused and keeps its draft until the server confirms the comment. Tapping a participant opens a native quick profile sheet. Speaking state comes from LiveKit participant events; the audience uses a compact horizontal preview with a paginated full list, and moderation remains role-gated. The dock keeps one primary participation action next to reaction and audio output when space allows. Secondary stage controls live in More; an invitation shows Accept and Decline directly. Stage membership and LiveKit publication permission determine mic eligibility. A listening manager joins an available seat directly and never enters the hand queue; the dock shows Stage is full when no seat is available. Minimizing returns to the previous route while keeping the app-scoped voice session active. Switching rooms asks the user to confirm leaving; hosts then use the existing successor-selection flow before the next room connects.

### Room comments

Comments are a continuous social feed with neutral rows for ordinary text and semantic containment for learning corrections. Consecutive comments from the same author keep each message independently addressable while reducing repeated identity details. Conversation and Activity show bounded recent previews; Comments gives the lazy feed the remaining room and opens at the latest message. Reading older messages preserves the current offset and surfaces a shortcut when new messages arrive. The shared `RoomComments` widget owns compact and expanded rendering. A fixed composer stays above system keyboard insets and retains the room-specific text, reply target and validated mention spans while the room remains active.

The composer posts the verified `TEXT`, `CORRECTION` and `GIF` comment DTOs. Text uses the service's 500-character limit; replies and loaded-participant mentions use the supported `replyTo` and mention ranges. Corrections show the original, corrected sentence and optional learning note in the lavender learning surface. The action sheet exposes only current service capabilities: reactions, copy, reply, correction, translation, and role-authorized pin, mute and delete. The client reconciles an ambiguous text-send response against the refreshed room snapshot before retaining a retryable draft, which avoids a duplicate send when the service accepted the comment but its response was lost.

Tapping a participant's avatar or name opens the existing quick profile. Long-press opens one compact sheet with the reactions and currently available actions; assistive technology reaches the same sheet through the comment's **Comment actions** semantic action. Comment semantics include the author's name, role, localized time and readable message content while keeping child controls independently focusable. The selected row remains recognizable under a restrained scrim. The sheet scrolls within 82% of the available height so small screens and enlarged text can reach every available action. Swipe toward the logical trailing edge replies by following the finger, giving one selection haptic at the threshold and returning the row to rest after release. The gesture reverses in RTL and ignores the system back-gesture edges. Reply is also available in the action sheet; selecting it retains the room draft and focuses the composer. Vertical list scrolling, system Back, and platform text/keyboard behavior remain native.

GIF search uses the existing KLIPY API with a build-time `KLIPY_API_KEY`, debounced queries, the service's medium content filter and HTTPS renditions from `static.klipy.com`; the control is hidden when no key is configured. The voice service returns only its latest 50 comments and currently has no older-comment cursor. Its translation operation currently returns `UNAVAILABLE`, so the UI reports that state rather than inventing translated content. No report operation exists in the verified contract and no report control is shown. Realtime comment snapshots continue to use the room's existing chat event; the comments feed does not add polling.

### Create a room

The shell action, discovery prompt and quiet-state recovery open one native Create Room sheet. It keeps the editable room title distinct from the optional room topic, pre-fills discovery context without opening the keyboard, and preserves the title while either exchange language changes. The language exchange has separate **I want to practise** and **For speakers of** roles. The fully tappable Ocean and Coral cards show the selected language code and full name, with a centred Ocean swap button and a pairing summary. Swapping moves the values atomically while role colours stay fixed. The title field opens one reviewed conversation starter at a time on demand; **Use as room title** applies it explicitly, and the selected state says that it is the room title. A starter never overwrites the room topic. The room topic and stage-seat selector stay collapsed until requested, with **Just chatting** and eight host-inclusive stage seats as defaults. Inside the tonal settings panel, Topic uses a rounded outline and the Stage seats stepper offers presets plus direct selection of every valid count. The inverse-surface Open room action stays separate. The sheet scrolls within the available height, moves its primary action above the keyboard and uses a full-screen layout for short windows or enlarged text. Profile-load and create failures retain the user's draft.

The shared language picker uses a full-screen route on compact windows and one constrained dialog on wider windows. It keeps the originating form mounted, selects and returns immediately, and groups profile languages before the alphabetical catalogue. Search covers display names, native names, aliases and codes, with Latin accent folding and Arabic mark normalization. Recent languages are omitted because no local recent-language preference exists. Language selection never starts room creation.

Room creation reuses the app-scoped `LiveVoice` session and existing server-authoritative flow. The verified `POST /api/v1/voice-rooms` request supports `title` (required, max 80), optional `topic` (max 255), `targetLanguage` (practice language), `nativeLanguage` (speaker-language role) and optional `maxStageSeats` (2–12, including the host, default 8). Flutter sends the selected topic and seat count with the title and both language roles. Topic is free text in this contract; there is no fixed create-topic catalogue. Visibility and initial activity are not supported, and form submission does not publish the host microphone. No endpoint, dependency or server business rule changed.

## People directory and social discovery

The native People directory mirrors the web’s labelled mode capsule and separates typed global search from language-filtered browsing. One modal presents both language roles, preserves uncommitted changes as a draft and applies them atomically. Compact windows use a scrollable sheet; wider windows use a dialog with the same controls. Large groups open the shared language search within that same surface. Applied language chips are individually removable. The screen retains its Explore query and each mode’s scroll position, and Connections leads to the existing Following and Followers lists. People cards distinguish the paired roles with Ocean and Coral and keep a supplied numeric score in secondary match details.

Settings uses connected, full-row targets, native controls and tonal theme choices. Preserve the existing accessibility, preferences, account confirmation and authentication contracts; do not expose unimplemented web-only settings.


The live People tab follows the Angular mobile journey: **For you** matchmaking, **Explore**, name or username search, and profile-driven language filters. Matchmaking uses `/users/matchmaking`; Explore uses `/users/explore`; both pass their supported language criteria to the user service. Typed search uses `/users/search` after two characters. The room invite sheet retains its existing server search behavior. Match reasons, language lists, follow state and live-room presence come from service responses; do not score, recommend or synthesize people locally.

## Notifications inbox

The production inbox uses the mobile-web categories **All**, **Unread**, **Rooms** and **Social**. It filters already loaded cursor pages locally because the verified GET contract has no category parameter; history clearing uses the server's existing filter parameter. Rows expose the actor, event, time and read state with contextual profile/deep-link, mark-read and remove actions. Empty states lead to a relevant next action, while load, pagination, request failure and SSE recovery remain visible. Notification preferences continue to use Settings. Do not present native push controls until Firebase token registration and delivery are configured.

## Account profile

The production Profile tab follows the Angular mobile overview order: identity and editing, server follower/following counts, an active-room return action when joined, editable languages, conversation details, achievements and member-since context. A compact completion prompt appears only when the profile has neither a bio nor conversation interests/objectives. Counts and membership date come from `GET /users/me`; keep those values when a profile mutation response omits summary fields. The screen container handles routing and upload actions, while `AccountProfileView` receives the profile and callbacks. Do not calculate social counts or profile progress locally.

Keep the screen's Riverpod container responsible for query, pagination, follow/block operations and restoration. `MemberDirectoryView` and `MemberDirectoryItem` receive server-backed values and callbacks. Use calm rows for Explore and connection lists, and concise tonal cards for matches. Keep language filters in a native bottom sheet, show quick spoken-language chips only when they help matchmaking, and preserve clear loading, empty, retry and no-learning-language states. At wide content widths, match cards may form two columns while Explore remains a single list.

## Intelligent interaction rules

- Keep actions specific to the current role, permissions, connection and server state.
- Keep the room session and microphone permission independent of navigation. Join muted and require an explicit action to unmute.
- Keep a draft after a failed send; clear it only after the operation is confirmed.
- Preserve search and scroll state on back where the feature already owns it.
- Do not add AI infrastructure, local scoring, fake delivery, invented recommendations or confirmation for a reversible action.
- Require consent for microphone capture and confirmation for destructive, privacy-sensitive or room-ending operations.
- Distinguish loading, empty, offline, failure, permission-denied and success feedback where they apply; keep existing content visible during refresh.
- Restore navigation and ephemeral screen context with Flutter and go_router restoration. Keep authentication in Auth0's credential manager, reconcile room membership with the server, and never restore microphone activation or serialize the Riverpod state tree.

## Layout, accessibility and localization

Use `go_router`, `NavigationBar` for compact windows and `NavigationRail` at 700 dp and wider. `SadaWindowMode` maps the current window to compact (<600 dp), medium (600–839 dp) or expanded (840 dp and wider); individual components still use their local constraints. Other shared breakpoints are 360 dp for extra-compact padding and 700 dp for the navigation rail. These are window thresholds, not device categories. Keep screens scrollable, content width constrained to 840 dp on wide windows and native sheets keyboard-aware. Dismiss page keyboards on drag. In expanded active rooms, stage and activity occupy one pane while comments use the other; both layouts consume the same app-scoped `LiveVoice`, and the fixed composer retains its controller and draft across resizing. Persist the expanded/collapsed state of room sections with room-scoped `PageStorageKey`s. When a voice room remains active, place its return control directly above compact bottom navigation and at the bottom of the content column beside a wide navigation rail; keep it on detail routes until the user returns to the room. The app selects one foldable sub-screen because current routes have no dual-pane interaction; follow RTL when choosing the pane. Respect safe areas, orientation changes, keyboard insets and the full system nonlinear `TextScaler` without clamping.

## Android and iOS adaptations

Keep one Ocean & Coral identity, one feature tree and one source of truth for room, people and account state. Use Material 3 navigation on Android. On iOS, use the Flutter team's `CupertinoTabBar` for compact global navigation, with the same destinations and shared `StatefulShellRoute.indexedStack` branches. At 700 dp and wider, use the existing navigation rail so five primary destinations remain reachable beside the content. Discovery changes from one column to two columns at 600 dp of available content width; the room model, tile action and provider remain shared.

Use `showAdaptiveDialog` with `AlertDialog.adaptive` for confirmations. Render destructive actions with the platform's destructive treatment and require confirmation only for irreversible or privacy-sensitive operations. Keep platform transitions and interactive back gestures on Flutter/go_router defaults; don't add a custom horizontal gesture that competes with iOS back. The in-app Cupertino widgets are Flutter-rendered controls and must not be described as UIKit views or as guaranteed Liquid Glass. Do not paint glass effects onto the SadaFM content layer.

Flutter's bundled `material_ui` implementation uses the Flutter team's `cupertino_ui` package for adaptive Material controls. Keep the matching Cupertino localization delegate in `AppLocalizations.localizationsDelegates`; adding a Flutter SDK Cupertino widget without its matching delegate can crash when it builds. The two packages are pinned by the lockfile and documented as a compatible pair.

For adaptive content, make layout decisions from current available width, not device names or orientation. Use 600 dp as the compact-to-medium reference for room discovery, keep the 700 dp rail threshold as an app-specific fit decision, and retain the 840 dp content cap. Keep background content edge-to-edge only where platform system insets protect touch targets and text. Confirm status and navigation bar contrast under gesture and three-button navigation on a built Android target before release.

`docs/PLATFORM_READINESS.md` records the code audit, actual device/tool availability, policy dependencies and verification still outstanding. Its audit is not a store-compliance declaration. In particular, in-app account deletion does not supply Google Play's required external request resource; the client currently has no user-report flow or report API; and server-sent in-app alerts are not APNs/FCM delivery. Keep these blocked on the real backend and store-owner inputs instead of adding simulated controls.

Use `EdgeInsetsDirectional`, directional alignment and localized `MaterialApp` labels. Support English, French and Arabic, including RTL layout and mixed-direction message content. Do not reverse the text direction of a message just because the surrounding interface is RTL. Do not use flags as language identifiers.

Keep native widget semantics and Flutter's reading-order focus traversal. Give icon-only actions a localized tooltip, retain readable status labels, avoid color-only state and keep touch targets at least 48 dp. Avatars are decorative when adjacent text already names the person. Use live regions for meaningful room join/reconnect/disconnect states and targeted invitations; do not announce each speaking change, reaction or timer tick. `SadaMotion` checks both Android's remove-animations setting and iOS Reduce Motion. Use scaled font metrics for responsive composition; never cap system text or shrink text to force a layout. Let `MaterialApp` select centralized high-contrast themes from system accessibility settings. Test Android and iOS tap-target guidelines, semantic labels, text contrast, high contrast, keyboard focus, 320 dp width, 200% text, landscape, keyboard insets, dark mode and Arabic RTL. Widget guideline results are not a VoiceOver/TalkBack certification; record manual device checks separately.

## Architecture and ownership

Keep the feature-first layout, Riverpod state and `go_router`. Screens watch providers and coordinate navigation; reusable feature widgets receive typed data and callbacks. `MemberIdentityHeader` is shared by the owner and public profile. Cross-feature primitives stay in `lib/design_system`; domain views stay in their feature. Do not add a generic widget framework or another state layer.

The server remains authoritative for authorization, matching, room membership, activity state, scores, achievements, notification state and persistent preferences. Keep demo fixtures and private-chat previews separate from the native production routes. UI changes must not change service contracts or promote a demo state to production.

## Acceptance and evidence

For UI changes, read this file, inspect the existing feature and tests, then implement the smallest complete interaction. Run formatting, analysis, unit/widget tests and the narrowest relevant integration test. Check a narrow Arabic layout, large text, dark/high contrast, reduced motion and a real rendered screen where available. Record exact commands and unavailable checks in `harness/build-log.md`.

## References

- [Material 3](https://m3.material.io/)
- [Google research behind Material 3 Expressive](https://design.google/library/expressive-material-design-google-research)
- [Flutter Material component catalog](https://docs.flutter.dev/ui/widgets/material)
- [Flutter `ColorScheme.fromSeed`](https://api.flutter.dev/flutter/material/ColorScheme/ColorScheme.fromSeed.html)
- [Flutter `ColorScheme` roles](https://api.flutter.dev/flutter/material/ColorScheme-class.html)
- [Flutter dynamic scheme variants](https://api.flutter.dev/flutter/material/DynamicSchemeVariant.html)
- [Material 3 color system](https://m3.material.io/styles/color/the-color-system/)
- [Flutter adaptive and responsive design](https://docs.flutter.dev/ui/adaptive-responsive)
- [Flutter accessibility](https://docs.flutter.dev/ui/accessibility)
- [Flutter automatic platform adaptations](https://docs.flutter.dev/ui/adaptive-responsive/platform-adaptations)
- [Android window size classes](https://developer.android.com/develop/adaptive-apps/guides/use-window-size-classes)
- [Android edge-to-edge](https://developer.android.com/design/ui/mobile/guides/layout-and-content/edge-to-edge)
- [Apple Liquid Glass guidance](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)
- [LiveKit Flutter audio](https://docs.livekit.io/transport/sdk-platforms/flutter/)
- [LiveKit speaker-output preference](https://docs.livekit.io/reference/client-sdk-flutter/livekit_client/AudioManager/setSpeakerOutputPreferred.html)
- [Apple App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- [Google Play account deletion policy](https://support.google.com/googleplay/android-developer/answer/13327111)
- [Flutter app architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations)
- [Flutter team's `material_ui` package](https://pub.dev/packages/material_ui)
- [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/)
