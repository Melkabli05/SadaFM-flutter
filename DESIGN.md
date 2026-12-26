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

## Cross-platform widget acceptance gate

Every new or modified widget, whether shared, feature-specific, demo or authenticated, must be reviewed against the relevant current Google and Apple component guidance. SadaFM's identity is shared; behavior should feel native on the host platform. This is a review requirement, not a claim that every existing widget has passed a device audit.

| Component or concern | Required behavior |
| --- | --- |
| Navigation and toolbars | Follow Android system back / predictive back and iOS interactive back conventions; use the available width for bottom navigation, rail or larger composition. Keep room continuity and the principal action intact. |
| Buttons, icon actions, chips and menus | Use recognizable native component roles, one visually dominant action, distinct destructive treatment, localized labels/tooltips and selected, disabled, pressed and focus states. Secondary actions stay discoverable without a required gesture. |
| Text fields, search, selection and settings | Prefer native fields and adaptive switches, sliders, pickers and dialogs when supported by the installed Flutter SDK. Preserve input, selection, keyboard visibility, validation and focus. Avoid duplicating operating-system behavior. |
| Lists, cards and loading | Respect familiar reading order, flexible content height, meaningful empty/error recovery and stable scroll position. Use lazily built collections when appropriate; avoid redundant headings, repeated actions and purely decorative cards. |
| Sheets, dialogs and overlays | Use platform-appropriate presentation and dismissal, safe areas, focus return, readable content at enlarged text sizes, and explicit confirmation for consequential destructive actions. |
| Typography and spacing | Choose compact semantic SadaTheme roles before custom sizing. Honor the user's full nonlinear TextScaler / Dynamic Type preferences; reflow instead of clipping, shrinking or capping. Keep visible controls and touch areas separate where useful. |
| Accessibility and motion | Use at least 48 × 48 logical pixels for actionable controls across SadaFM (Material recommends 48 dp; Apple's standard minimum is 44 pt). Maintain text contrast, meaningful labels and state, traversal and keyboard support; honor Reduce Motion and high contrast. Do not rely on color, animation or swipes alone. |
| Voice-room and realtime widgets | Prefer recognizable microphone, speaker, audience, activity and comment interactions. Preserve sessions/drafts across adaptive changes; explicitly present permission, reconnect, muted and ended states. Announce only meaningful changes to avoid noisy screen readers. |

**Review procedure:** identify the actual widget and intended platform behavior, check the relevant official component page and installed SDK, reuse the existing themed/native implementation first, and record any necessary departure. Verify supported small/large window layouts, keyboard, English/French/Arabic RTL, enlarged text, dark/high-contrast themes, reduced motion, focus, and applicable loading/error/permission states. Add focused widget tests for changed behavior and verify VoiceOver/TalkBack and native interactions on devices before claiming platform compliance. Preview and live use the same acceptance criteria.

Use the shared `SadaLoadingIndicator` for indeterminate waits: Material circular progress on Android, Cupertino activity indicators on Apple platforms, a static waiting cue with the same semantic label under Reduce Motion, and visible localized loading text on standalone states. Compact inline indicators retain the surrounding control's label and size. Never substitute an indeterminate indicator for real, measured achievement or speaking-turn progress. Quiet Hours uses the platform time picker (Material on Android, Cupertino wheels on Apple platforms); selection changes the local schedule only after Apply and persistence still requires Save. Activity switches use Flutter's adaptive constructor.

Context actions in discovery, chats, notebook, profiles, alerts and participant management use the existing shared anchored menu, with 48 dp targets, labeled icons, keyboard focus return, a Cupertino press control on Apple platforms, and explicit destructive separation. If permission or busy state invalidates the menu, disable its actions and dismiss it. The specialized iOS in-room header keeps its existing Cupertino action sheet. Destructive preview chat-history clearing asks for confirmation, uses chat-specific wording and preserves unsent text while dropping the invalid reply target.

Official references:

- [Google Material Design 3](https://m3.material.io/) and [accessible component structure and targets](https://m3.material.io/foundations/designing/structure).
- [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/), [designing for iOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-ios), [layout](https://developer.apple.com/design/human-interface-guidelines/layout), and [buttons](https://developer.apple.com/design/human-interface-guidelines/buttons).
- [Flutter adaptive and responsive design](https://docs.flutter.dev/ui/adaptive-responsive), [automatic platform adaptations](https://docs.flutter.dev/ui/adaptive-responsive/platform-adaptations), and [accessible UI design](https://docs.flutter.dev/ui/accessibility/ui-design-and-styling).

## Brand and themes

Deep Ocean, Warm Coral and Soft Iris form the shared Flutter identity, over quiet light and deep cool-neutral dark surfaces. Ocean leads everyday communication and selection; Coral is voice-room and social energy; Iris marks learning and corrections. Keep the existing mark, domain and native layout. This changes Flutter and its native launch surfaces, not the web theme or any backend behavior. Default to Light without an explicit preference; retain Light, Dark and System choices.

`lib/design_system/theme.dart` owns Material roles and supporting surfaces. High contrast uses the Flutter fidelity scheme for accessible neutral, error and boundary roles. State must remain identifiable with a label or icon and not depend on a wash, hue or animation.

| Role                                         | Light                             | Dark                              | Intended use                                           |
| -------------------------------------------- | --------------------------------- | --------------------------------- | ------------------------------------------------------ |
| Background / on-background                   | `#F7FAFA` / `#142324`             | `#10191C` / `#E1EEF0`             | App canvas and its text                                |
| Surface / on-surface                         | `#F7FAFA` / `#142324`             | `#10191C` / `#E1EEF0`             | Content and overlay surfaces                           |
| Surface dim                                  | `#E0E9EA`                         | `#10191C`                         | Lowest lit surface / darkest dark surface              |
| Surface bright                               | `#FFFFFF`                         | `#3D484D`                         | Brightest surface in each scheme                       |
| Surface container lowest                     | `#FFFFFF`                         | `#0B1317`                         | Raised content on dark or light canvas                 |
| Surface container low                        | `#F2F6F7`                         | `#172329`                         | Subtle grouped content                                 |
| Surface container                            | `#EFF4F4`                         | `#202D32`                         | Grouped panels and input surroundings                  |
| Surface container high                       | `#E5EDEF`                         | `#29383E`                         | Emphasized nested surface                              |
| Surface container highest / surface variant  | `#D5E3E6` / `#E5EDEF`             | `#34454B` / `#34454B`             | Strongest neutral container / variant                  |
| On-surface variant                           | `#42585C`                         | `#ADC3C8`                         | Supporting text and secondary icons                    |
| Outline / outline variant                    | `#718588` / `#BDCCCC`             | `#8FA2A7` / `#415159`             | Functional boundaries / quiet dividers                 |
| Primary / on-primary                         | `#005C66` / `#FFFFFF`             | `#9AEAF5` / `#00363E`             | Communication, navigation, microphone                  |
| Primary container / on-primary-container     | `#D3F4F6` / `#004850`             | `#16434B` / `#C0F1F6`             | Selected state, spoken-language information and tonal actions        |
| Primary fixed / fixed dim                    | `#D3F4F6` / `#9AEAF5`             | Same                              | Fixed primary role pair across schemes                 |
| On-primary-fixed / fixed variant             | `#00363E` / `#16434B`             | Same                              | Text on fixed primary roles                            |
| Secondary / on-secondary                     | `#B54E3E` / `#FFFFFF`             | `#FFB49F` / `#511E16`             | Social emphasis and conversation starters              |
| Secondary container / on-secondary-container | `#FFE1D9` / `#84342B`             | `#66382E` / `#FFD9CE`             | Coral social accents and tonal social activities only — never selected state |
| Secondary fixed / fixed dim                  | `#FFE1D9` / `#FFB49F`             | Same                              | Fixed secondary role pair across schemes               |
| On-secondary-fixed / fixed variant           | `#84342B` / `#66382E`             | Same                              | Text on fixed secondary roles                          |
| Tertiary / on-tertiary                       | `#65549B` / `#FFFFFF`             | `#D1BFFF` / `#372054`             | Creative activities and learning-language accents      |
| Tertiary container / on-tertiary-container   | `#EEEAFF` / `#4F387C`             | `#413563` / `#F1E8FF`             | Learning-language information and tonal activity state |
| Tertiary fixed / fixed dim                   | `#EEEAFF` / `#D1BFFF`             | Same                              | Fixed tertiary role pair across schemes                |
| On-tertiary-fixed / fixed variant            | `#372054` / `#413563`             | Same                              | Text on fixed tertiary roles                           |
| Error / on-error                             | `#BA1A1A` / `#FFFFFF`             | `#FFB4AB` / `#690005`             | Errors and destructive states                          |
| Error container / on-error-container         | `#FFDAD6` / `#410002`             | `#93000A` / `#FFDAD6`             | Error messages and destructive tonal surfaces          |
| Inverse surface / inverse on-surface         | `#29383E` / `#ECF3F4`             | `#E1EEF0` / `#26353A`             | Inverse transient surfaces                             |
| Inverse primary                              | `#9AEAF5`                         | `#005C66`                         | Inverse emphasis                                       |
| Surface tint / scrim / shadow                | `#005C66` / `#000000` / `#000000` | `#9AEAF5` / `#000000` / `#000000` | Elevation tint and overlays                            |

### My profile

- Let the portrait and name lead in one tonal Ocean surface. Keep followers and following together as a connected pair, and give Edit profile the only filled action in the identity card.
- Use wide, individually readable language tiles on phones, and only put learning tiles side by side when both have room (480 dp of content width, ordinary text size). The Ocean spoken-language mark is circular; the Iris learning mark uses a softer asymmetric shape. Keep proficiency written out.
- Frame the bio in a quiet surface with no generated filler. Keep the existing Conversation and Availability sections and do not add mock badges or activity claims. Use Material press feedback and no idle animation.
- Weekly availability previews saved days as a non-interactive week strip. Its Iris schedule sheet uses stacked day cards with localized times and the saved time zone. Short schedules use a short sheet; the list scrolls on small or large-text layouts. Do not imply live presence or convert time zones.

- Edit profile groups identity and language controls into the same tonal surfaces as My profile. Save stays outside the scroll area and above the keyboard. Conversation preferences and Weekly availability open separately. Edit one day at a time with labeled time buttons, or apply a preset. Day navigation never changes the draft. In demo mode changes are local until Save; signed-in validation and restoration remain unchanged.

### Settings

- On mobile, lead the index with the saved theme and app language. Group experience and account destinations with connected shapes; keep other rows quiet and tap anywhere on a row to open it.
- Only surface controls people can actually use. The offline index offers local Appearance and Blocked people; signed-in device and server controls stay on their existing pages. Unknown preferences use a descriptive label, never an invented value.

### Conversation energy and state cues

- [Google's color pairings](https://design.google/library/google-ai-era-visual-identity) and [Gemini's directional cues](https://design.google/library/gemini-ai-visual-design) are references, not visual templates. Ocean → Sky (#8CCEFF) has Electric Aqua (#3DE6EE) for active audio. Coral → Rose (#FFB7CF) has Guava (#FF7898) for a fresh confirmed live alert. Iris → Periwinkle (#C3CBFF) has Lilac (#A38AFF) for fresh corrections. Keep each overlap local to the indicator, not across a reading surface. The daily card retains a quiet blue wash; a verified featured room uses solid Coral and transitions to Ocean while joining. Language profile tiles, primary buttons, swipe actions and the rest of the controls stay solid. No decorative looping, no gradient on the app canvas. Reduce Motion and high contrast keep static labeled cues.
- Directional energy is a short leading-to-trailing sweep with a concentrated front and soft tail, clipped to the cue. It mirrors in RTL. A verified, unmuted speaker gets one sweep on speaking onset, then a steady ring or mini-player waveform, without pulsing during speech. A fresh confirmed live alert or correction runs only the unexpired part of the same 450 ms cue; scrolling back does not replay it. Reduce Motion and high contrast skip the sweep entirely. Keep icons, labels, and touch targets still.
- Availability and audio confirmation reuse the same sweep, attached only to “Live now,” “In this room,” or “Connected.” Animate the transition from unconfirmed to confirmed for the same visible item, not an already-confirmed row on entry. Unknown, ended, reconnecting, and failed never trigger a success cue. Nothing changes shape or size to make room for the motion itself.
- Selected states and normal tonal actions use the primary container and its ink. Coral identifies social content only, not generic selection. Spoken/native language uses Ocean and learning-language context uses Lavender. Neutral surfaces group routine content.
- Confirmed participation appears beside the host metadata, not on a duplicate status line. The featured live banner uses its orange accent; stale counts are never shown as confirmed live. Correct-answer state uses green (`SadaAccent.positive`); speaking uses Ocean/Aqua with a recognizable state indicator. Connected audio uses an Ocean sensors icon and label. Unknown availability, reconnecting, ended and muted states stay distinguishable and never masquerade as live/success. Use neutral containment for Leave; reserve Material error roles for confirmed failures, incorrect chosen answers after a reveal, and destructive actions.
- Activity accents: Hot Seat uses Coral, Quiz Lavender, Word Clue Ocean; Two Truths uses Rose, Story Chain Periwinkle and Poll Amber. These extra paired tokens live only in `SadaAccent` and are not global selection colors. Result chips use actual revealed answer indices and current server-provided choice, not inferred results or scores.
- Alerts preserve actor identity and a small event mark: Coral for room activity, invitations and follows; Lavender for comments. Confirmed joinable rooms receive a Coral container; joining/returning receives Ocean. Ordinary unread rows use restrained Ocean tint, explicit unread labeling, a dot, and text emphasis. Connection and availability remain separate.
- Keep native ripples, safe areas, keyboard insets, system back, adaptive dialogs and modal sheets. Use the existing bounded Flutter motion rather than porting CSS keyframes. A static state must remain meaningful when reduced motion is active.

### Google app references: borrow the behavior, not the skin

**Less effort. More connection.** Use SadaFM mobile web for page structure and action hierarchy, Google apps for interaction patterns, and native Flutter controls for platform behavior. A screen should feel quiet while reading, tactile while acting, and warm while meeting someone. Do not copy Google's colors, icons, app chrome, or branding.

| Reference | What to use in SadaFM |
| --- | --- |
| [Gmail's search and inbox hierarchy](https://blog.google/products-and-platforms/products/gmail/gmail-design-update/) | In Rooms, People, and Chats, make search easy to find and show only filters that narrow the results. Keep one persistent entry point for the main action. Prioritize a room title or person's name over chips, counters, and controls. |
| [Google Messages voice notes](https://support.google.com/messages/answer/6080324?hl=en) | Keep recording, review, and send distinct. Show elapsed time and a waveform only when backed by captured audio. Stop opens a review; it never sends. Make Play, Send, and Discard reachable without a gesture. A swipe can reveal an action but must not trigger it on release. |
| [YouTube's Miniplayer](https://support.google.com/youtube/answer/9162927) | Let people browse without interrupting an active voice room. Keep one compact bar with room identity, confirmed microphone state, a prominent return target, and separate Mic and Leave controls. Collapse it above the keyboard rather than covering the composer. This is a continuity pattern, not a video feature. |
| [Google's Material 3 Expressive research](https://design.google/library/expressive-material-design-google-research) and [AI-era visual identity](https://design.google/library/google-ai-era-visual-identity) | Reserve stronger color, shape changes, and motion for meaningful actions or changes of state. Keep SadaFM's Ocean & Coral palette, the daily prompt's blue treatment, and separate live-room cues. No idle animation on reading surfaces. Use shared motion tokens and a reduced-motion equivalent. |

Review in this order: shared navigation, sheets and motion; Rooms and the persistent room banner; then Chats, Profiles, Alerts, and Settings. Compare matched mobile-web and Flutter states, including loading, empty, offline, and errors. Verify large text, RTL, keyboard and safe-area behavior, Reduce Motion, and native back/dismiss on Android and iOS. Check VoiceOver and TalkBack on devices before claiming accessibility parity. Don't invent unsupported states or controls for the sake of a screenshot.

### Mobile web parity

Use Angular mobile as the reference for page structure, component hierarchy and action placement. Keep Flutter-native gestures, focus, back navigation and keyboard handling. Use the same Flutter presentation in the signed-in app and preview when the capability matches. Keep unsupported or unverified actions out of the signed-in app.

| Web surface | Flutter layout |
| --- | --- |
| Rooms | Discovery banner first, then Happening now, language filters and title-first room cards. Keep host and participant controls close to Join or Return. The daily card uses its own soft blue wash, a short Today eyebrow and adjacent Start a room / Another idea actions. Another idea changes the topic without opening setup; Start prefills the editable room form. Fade only the changing headline, never the controls, and disable the transition for reduced motion. |
| Room setup and pickers | Room title, paired language choices and expandable room settings above Open room. Search stays above scrolling results. Use a phone bottom sheet, a full-screen language route only when space is too tight, and a wide dialog. |
| Voice room | Small fixed title bar with language and a people icon plus localized attendance. Reconnecting and offline replace the count in place; live announcements stay separate from the title. Only the demo stage carries a preview badge. The down chevron minimizes without leaving. Keep the title and metadata leading-aligned between Minimize and a role-aware More menu. Leave and standings live in More; medium and wide layouts can show the Coral Invite shortcut. The shortest keyboard layouts keep a title cue when space allows and use the dock for room actions. iOS uses the 44pt Flutter Cupertino navigation bar and room action sheet. At large text sizes it gives the title a full-width second row. Android uses a 56dp Material top app bar, anchored overflow. Titles default to 16sp/24 line height on Android and 17pt/22 on iOS (14sp/20 and 15pt/20 in the compact keyboard cue). Metadata uses native supporting body 12sp/16 and 13pt/18. Keep 48dp-wide navigation targets, native bar heights and uncapped system text scaling. The connection announcement stays mounted even without a visible header. Keep the stage above conversation, independent mini-player and native audio controls. |
| Chats | No duplicate inbox title bar. A single Ocean New chat FAB floats at the logical end above tabs and room controls, hides for the keyboard, and leaves scroll clearance at the end of the list. Search sits above the inbox filters, and time/unread cues aligned beside identity. The recipient picker starts with known recent chats and uses compact avatar/name/handle rows, not inbox previews. The demo also exposes its local people list; signed-in search remains server-backed. Use neutral grouped bubbles, a compact room-invite shortcut in the header, and the same slot for idle mic and Send. Inbox swipes reveal Pin/Unpin on the leading side and Mute/Archive on the trailing side without applying them; a message swipe adds a reply quote without sending or taking keyboard focus. Keep menu alternatives for both. Inbox swipe geometry follows the Material list reference: a rounded moving row and adjacent full-height icon pills, with a stronger solid fill on the outermost action and no gradient. |
| People, Profile, Alerts and Settings | Show people and languages before secondary actions, keep state controls quiet, group alerts by their type, and make appearance choices preview their respective themes. Phones use a settings category index and dedicated detail routes. The Chats dock omits Create room while keeping the New chat action and any in-room player. |
| Entry and onboarding | Keep a single Sign in action, step progress and one primary continuation action. Use searchable sheet pickers for mobile and do not simulate public-room or login state. |

Verify each screen and its component interactions separately. Similarity of a layout is not evidence that backend, device, or browser-only features are at parity.

### My profile

- Put the avatar beside the name, handle and saved country. Use compact Ocean and Lavender language labels, then connection counts, Edit profile, and the read-only public preview. Change the photo from the avatar control. The private Notebook opens the same saved words as web; add vocabulary only from a revealed Word Clue answer.
- Show a green room summary only for the confirmed owner of a connected, fresh room; the CTA returns to that session without reconnecting. The mini-player remains available separately.
- Put full-width spoken-language tiles above paired learning tiles and their accessible proficiency labels. Stack the pair on tight screens or at large text. Keep language edits on the existing picker and proficiency actions.
- Use quiet interests and learning goals. The availability summary describes the saved weekly schedule, not online presence; the weekly sheet preserves the recorded timezone. Earned badges come from the server, with at most three in the profile and a link to the gallery. Never fill empty sections with invented data.

### Preview parity and visual review

- The offline preview keeps sample data explicit. Reuse the real mobile dock, discovery cards, room creation sheet, room return bar, comment input, participation control, chat bubbles and composer, and proficiency sheet; sample data is not a reason to maintain different layout primitives.
- On native compact windows, Create room is a separate Rooms FAB, not a tab. On the compact web/desktop dock, move Create above the capsule if needed to preserve 48 dp destinations. Wide windows keep Create in the rail.
- Keep a single compose action in Chats, the aggregate unread count in the Alerts badge (or its accessible hint at extreme text enlargement), and spoken/learning languages before secondary profile content. Use a quiet secondary action for Follow; don't put demo-only awards in the profile.
- The shared filter strip scrolls horizontally at ordinary text sizes and wraps at enlarged text. Preview and signed-in inbox rows share typography, unread and muted semantics; only signed-in messages show the authoritative timestamp. Recipient search and results share a bounded, keyboard-aware scroll surface.
- The profile uses the same identity and tonal language tiles in preview and signed-in screens. Render @handles left-to-right independent of page direction. Public contact and verified room actions precede secondary details; connection counts stack when text grows. Use the persistent room-return bar rather than a second profile-specific action.
- A single spoken/learning pair uses rounded outer corners and a tight seam. Multiple languages keep independent adaptive cards.
- Activity selection uses localized icon-and-label choices and full-width quiz answer rows; confirmed answer/mistake cues remain semantic. When the keyboard is visible, activity access moves to More and the microphone/participation, Send, More and Leave remain accessible. A draft alone never replaces the activity entry point. The composer is constrained to the content width.
- Before calling a visual pass complete, inspect actual screens in light and dark, including a narrow phone and large RTL text. A passing build and widget suite do not verify appearance, real sign-in, or physical-device behavior.

## Typography

Use [Material 3 typography](https://m3.material.io/styles/typography/overview)
and [Apple HIG typography](https://developer.apple.com/design/human-interface-guidelines/typography).
The locked Flutter-team `Typography.material2025` supplies all 15 baseline
and 15 emphasized styles, platform typefaces and script geometry. Use semantic
roles instead of feature-specific font sizes and global text shrinking.
Android uses Material's native baseline geometry; iOS maps everyday roles to
Apple's default Dynamic Type metrics through the same shared theme.

| Semantic role | Android | iOS |
| --- | --- | --- |
| Page title | 22sp / 28 | 22pt / 28 |
| Onboarding headline | 24sp / 32 | 22pt / 28 |
| Section, sheet, dialog title | 16sp / 24 | 17pt / 22 |
| Reading / input (body large) | 16sp / 24 | 17pt / 22 |
| Compact reading / conversation | 14sp / 20 | 15pt / 20 |
| Small buttons | 14sp / 20 | 15pt / 20 |
| Medium buttons | 16sp / 24 | 17pt / 22 |
| Supporting detail | 12sp / 16 | 13pt / 18 |
| Navigation label / participant name | 12sp / 16 | 12pt / 16 |

Use emphasized variants for meaningful information (for example an activity
prompt) and semibold for semantic titles; do not make every headline heavy.
The welcome screen retains its editorial type and special circular sign-in
caption. Expressive button sizes select their built-in typography; the theme
sets the 48dp target floor, not a single font size for every button.
Standard Material bars and list tiles use a 56dp baseline; text inputs have a
48dp minimum, search bars 56dp, and the bottom navigation bar 64dp before system
insets. These are minimum or ordinary-text dimensions, not height limits.
General page gutters remain 8dp below 360dp, 12dp below 600dp, and 16dp at medium widths. Active voice-room gutters use the room-specific layout rule below.

Voice rooms retain compact 16sp/17pt titles, 14sp/15pt section titles,
12sp participant names and 14sp/15pt activity prompts. Use readable body
styles for conversation and corrections, with 12sp/13pt supporting metadata and 11sp/pt used only for the smallest badge cues. Tabular timer numerals avoid shifting as counts change.
All sizes are unscaled defaults; retain full nonlinear system TextScaler,
reflow or scroll at larger sizes, and keep interactive targets at least 48dp.

No font asset or dependency is bundled: use Material's Roboto and Cupertino
system typefaces and platform script fallback, including Arabic shaping.
Keep locale-specific geometry in Typography rather than overriding every
headline's line height and tracking in TextTheme. Verify English, French and
Arabic, dark and high contrast, and actual Android/iOS device scaling before
claiming physical-device compliance.

## Spacing and shapes

Use the 4 dp spacing rhythm in `Space`: 4, 8, 12, 16, 20, 24, 32, 40 and 48 dp. Page margins are 12 dp on compact windows and 16 dp on medium windows; content is capped at 840 dp on wide windows. Controls keep at least 48 dp targets.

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

Rooms, People, Chats, Alerts and Profile share the same router and preserved stacks in demo and signed-in modes. Android uses a Material navigation bar with equal-width labeled destinations and Ocean selection; it is tap-first and never competes with the platform Back gesture. On iOS 26+ with a compatible SDK build, an embedded stock UIKit tab bar owns the system rendering, localized titles, badges and selection feedback. iOS without that bridge uses Cupertino; very large text on fallback surfaces uses the labeled layout without scrubbing. Wide screens still use the navigation rail. Keep Create out of the tab set: on compact iOS and Android, it is a trailing Rooms FAB above the room player and tabs, on the right in LTR and mirrored in RTL. Let the list scroll under the FAB, with end padding so the final Join or Return can scroll clear. Hide the FAB while the keyboard is open. Use the Ocean surface and a fixed-size expressive shape that firms on press, without a shape change under Reduce Motion. Keep the existing mini-player independent and visible above the tabs; standalone UIKit does not promise controller-driven scroll minimization or a native tab accessory.

The expressive capsule remains available to Flutter web and other non-mobile previews. Its Ocean pill follows horizontal drag frame by frame without moving any hit target. An off-dock drag cancels, taps or releases commit one destination, and the pill/label/Create slot ease together without overshoot. RTL mirrors the gesture and reduced motion snaps to the final state. A rail is available on wide layouts.

### Voice-room action toolbar

Use one floating Material capsule for participation, reactions, activities and More. The separate Leave control uses a higher neutral surface without changing the departure flow; ending a room for everyone remains destructive. Keep the 56 dp participation/Leave targets and 48 dp secondary targets fixed as media state changes; the capsule is 64 dp at ordinary insets and removes its vertical padding while typing. Use SadaShapes and SadaMotion for the confirmed mic/raised-hand transition. The toolbar is an action surface, not app navigation, and never auto-hides while reading comments or typing (including the preview). Secondary audio and moderation actions live in a native contextual sheet.

## Motion

The official Expressive button variants supply their Material interaction feedback. `SadaMotion` defines one shared timing scale: instant (0 ms), fast (100 ms), standard (200 ms), emphasized (300 ms) and extended (450 ms). Local transitions use `spatialCurve` for position and size changes or `effectsCurve` for color and icon changes. Each duration passes through `SadaMotion.duration`, which respects Android's remove-animations and iOS Reduce Motion settings. Navigation, sheets and dialogs keep Flutter's native platform transitions. Use the locked package’s official Fast Spatial spring for reaction glyphs. Keep navigation geometry on a bounded curve without bounce, and use zero-duration transitions when the system requests reduced motion. Do not animate audio, progress or game outcomes from guesses; render authoritative server state.

Direct-message and room-comment reactions share a compact count pill. Only a change to your selected reaction animates the emoji once; history, count refreshes and removals stay still. Demo reactions remain local; signed-in reactions wait for conversation state. Chat messages and room comments use the same anchored preview, seven localized quick reactions and grouped menu rows in live and demo. The menu opens with a fast fade, not a sheet slide, follows logical alignment, and scrolls as one surface when height is constrained. Room and chat adapters retain their own permissions and reaction formats. Create Room and session sheets keep the native slide with a shorter dismissal, or open and close instantly in reduced motion.

Use the LiveKit participant speaking state for stage avatar rings. Fade the ring in and out at speech boundaries without shifting the avatar or running an idle loop. Mute wins over a stale speaking state. Keep the localized speaking label available on focus and use the same static ring immediately in reduced motion. The offline demo does not invent speaking activity.

Live-room listeners and speakers can explicitly switch between speaker and phone earpiece using LiveKit's audio manager. Never force the speaker over a wired or Bluetooth route, auto-change output after a route event, or connect output choice to microphone consent. On Android, request the nearby-device permission only after the user chooses to join a room. If they decline, continue audio through the phone and offer a retry or settings path. A route change must not unmute the participant.

### Contextual menu

Use `SadaContextMenu` from `lib/design_system/context_menu.dart` for short anchored menus. Pass `SadaMenuAction` items with localized labels, icons and callbacks. Optional `tooltip` and `icon` customize the trigger. Use a null callback for an unavailable item, or omit it if it does not apply. The component keeps flat icon-and-label rows on one rounded tonal surface, with a thin divider before destructive actions and error-colored text and icons. It handles anchoring, focus and reduced motion. Feature screens still decide which actions are permitted and when to confirm.

## Flutter compatibility

The project uses Flutter 3.50.3 and Flutter team's `material_ui` 1.14.0, already present in `pubspec.yaml` and the lockfile. The package is the official Flutter Material library.

| Capability | Current implementation |
|---|---|
| Expressive `FilledButton` and tonal variants | Enabled in the app theme |
| Expressive `OutlinedButton`, `ElevatedButton`, `TextButton`, `IconButton` and `FloatingActionButton` variants | Enabled in the app theme |
| Expressive selectable icon-button states | Use native `isSelected`/`selectedIcon` where that interaction is genuinely a toggle |
| Material shape catalog and morphable `MaterialShapeBorder` | Used for the voice mark and achievements; otherwise prefer standard shapes |
| Material Expressive physics-based spring system | Official `Springs` tokens are used for reaction feedback; route and layout transitions remain bounded |
| Material Expressive emphasized type | Official `Typography.material2025` baseline and emphasized roles; iOS Dynamic Type baseline mapping |
| Material Expressive loading | Official `LoadingIndicator` available from 1.14; targeted adoption requires reduced-motion and layout checks |
| Search, segmented selection, navigation, sheets, dialogs, chips, progress and forms | Use native `material_ui` widgets and standard component theming |
| Expressive button groups, split buttons and expressive toolbars | No matching stable component is used in this app; use simple native actions and standard selection/menu patterns |

The current Flutter package has partial Expressive support; setting `useMaterial3: true` alone is not full M3 Expressive. Do not add a separate Expressive library to imitate missing components. Reassess the compatibility table when the locked Flutter package changes.

## Feature direction

| Feature | Treatment |
|---|---|
| Authentication and onboarding | Focused, welcoming identity; short native forms; explain private profile fields |
| Room discovery | A contextual conversation prompt, preferred languages, live rooms and direct Join; keep the active voice session available |
| Voice rooms | Keep the room title in the native app bar, with compact language, attendance and topic context; prioritize actual speakers and audience, with fixed permission-aware stage actions and native sheets for details and host actions |
| Engagements | Semantic activity tones with clear server-owned prompt/result state, positive/incorrect revealed answer cues and a compact native launcher |
| People and profiles | Tonal server-backed match cards, calm Explore and connection rows, an account profile overview backed by profile and social data, and no local match score |
| Achievements | Distinctive server-backed progress summary, practice metrics, category filters and badge progress; render server-owned totals without local scoring |
| Private messages | Native Chats tab; tonal incoming/outgoing messages, native request actions, composer and retry, compact voice-note playback and a contextual native recording sheet, read-only highlighted reply context, compact and readable at enlarged text |
| Notifications | Quiet server-backed inbox with All, Unread, Rooms and Social filters, cursor paging and empty-state actions |
| Settings | Compact category index grouped by Experience and Your account; dedicated native appearance, notification, privacy and account routes; wider layout retains the existing expandable overview |

## Entry and onboarding: official Material 3 and platform mapping

Use [Material 3 for Flutter](https://m3.material.io/develop/flutter), [Material buttons](https://m3.material.io/components/buttons/), [chips](https://m3.material.io/components/chips/guidelines), [Google Expressive Design research](https://design.google/library/expressive-material-design-google-research), and Apple [Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding), [Entering data](https://developer.apple.com/design/human-interface-guidelines/entering-data), and [Managing accounts](https://developer.apple.com/design/human-interface-guidelines/managing-accounts).

- Keep the black welcome, original logo, editorial photo shapes, clear example-room label and one clearly dominant Sign in action. Use actual Expressive filled button sizing and a Lavender tonal Create account, not an outlined control painted as filled. On compact/large-text windows, both entry actions remain immediately accessible. Keep the existing bounded entrance and press feedback; do not animate waiting under Reduced Motion. Both actions call the same existing Auth0 flow; Create account supplies the existing signup hint. Do not invent Google/Apple login methods or public room access.
- Keep the three validated steps, name and private gender first, optional profile details, native language then at most two learning languages, optional goals/interests last. Use a native determinate LinearProgressIndicator and localized step count, semantic progress announcements, medium/round 56dp primary Continue/Finish, a visible busy label, and inline save failure next to the primary action. Keep the draft and existing retry semantics. iOS uses a Cupertino navigation bar and visible Back on the next steps; Android retains the Material toolbar and thumb-zone Back. At enlarged text retain a full-width accessible footer fallback rather than squeeze header actions.
- Use native text fields with system selection menus, autofill hints, keyboard dismissal and existing validation; exclusive choices use checked ChoiceChip on Android or adaptive RadioGroup/RadioListTile checkmarks on iOS. Optional country search uses actual SearchBar with clear, keyboard-safe native sheet presentation and unchanged local country options. Use the same shared adaptive language picker and system text selection, no duplicate Close on iOS.
- Reuse the owner Profile's native language tiles for explicit Ocean spoken and Lavender learning labels. Learning proficiency opens the existing adaptive radio sheet including Remove; adding uses the shared native extra-small tonal action with 48dp target. The two-language cap, deduplication and actual proficiency values remain unchanged. Goals/interests use checked native FilterChip with selected/unselected shape and role-paired foreground; preserve optional selections and limits. Retain the full nonlinear TextScaler, Arabic RTL, high contrast, dark mode and Reduced Motion. No new permission, endpoint or account requirement.

### Responsive onboarding layout

Follow Material's [canonical layouts](https://m3.material.io/foundations/layout/canonical-layouts), [spacing guidance](https://m3.material.io/m3/pages/spacing), and Flutter's [adaptive layout](https://docs.flutter.dev/ui/adaptive-responsive/general) and [input accessibility](https://docs.flutter.dev/ui/adaptive-responsive/input) guidance. Adapt from available constraints rather than device or orientation names.

- Below 600dp, keep a single scrollable form with 8dp gutters on extra-compact screens and 16dp on regular phones. Short windows and keyboard-open states use a shorter step header with a smaller baseline text role and no decorative icon. Keep full system scaling and the actual measured 56dp primary action above the keyboard, with a quiet neutral Back and a subtle separator. Very large localized Sign out labels become a descriptive 48dp icon action with tooltip rather than overflowing the app bar.
- At 600–839dp, center the same form at a 560dp maximum. At 840dp and wider with normal text, use a constrained 840dp supporting-pane composition: step progress and a read-only overview on the logical start, the single form on the logical end. The primary action follows the form and aligns to the logical trailing edge at 240dp; pin it again for short or keyboard-open windows. Large text returns to the single-column arrangement. Reflow does not recreate draft values or change required-field validation. No duplicate active form, button, or step navigation.
- Keep required identity fields visually separate from one neutral optional-details card. Learning cards have a consistent 8dp gap and reuse the responsive Profile grid. Group goals and interests into native neutral filled cards with wrapping chips. Avoid empty decorative cards or unnecessary copy.
- The welcome remains black, and mobile retains the established expressive circle/portrait layout. On sufficiently wide normal-scale windows (>=840dp with >=500dp height), separate account actions and the supporting labeled illustrative content into the same bounded two-column layout. Sign in and Create account remain directly accessible above the fold; at enlarged system text, use a smaller headline role and put the primary actions before supporting copy. This preserves full text scaling without new behavior or invented rooms.

## Rooms discovery and participation

Rooms discovery uses a semantic directory heading, a pinned filter row in the signed-in feed, and room groups. Both the signed-in feed and preview use the same available-width card-grid rule; use one column when system text is enlarged. Browseable rooms come first. When a loaded directory has no visible rooms and the user can start one, a reviewed local topic is chosen by day and can be changed manually or dismissed for that day within the restored discovery session. Profile interest and learning-objective codes select matching topic categories when those preferences exist. Prompts are localized in English, French and Arabic, with English topic text for other exchange languages. Starting from the prompt opens the existing native room form with the topic and language prefilled; both remain editable. A room card shows server title, language, participant count and host. Its named Join action uses the existing authorized, muted route. Pull-to-refresh retains the current feed on request failure. On success it starts a fresh REST page and reconnects to the language-scoped discovery feed for a new snapshot.

### Official Material 3 component mapping (Rooms)

Use the [Material 3 Flutter implementation guide](https://m3.material.io/develop/flutter), the individual [Material 3 component guidance](https://m3.material.io/components/), and the locked Flutter-team `material_ui` API as the source of truth. Match purposes and interaction states, not simply visual silhouettes.

| Surface or interaction | Installed implementation and rationale |
|---|---|
| Loaded-room search | Native `SearchBar` with the shared search theme, localized hint and clear action. It filters loaded results only. |
| All rooms / For you | Native single-select `SegmentedButton`, horizontal by default and vertically stacked at large text or narrow widths. |
| Language filters | Native `ChoiceChip` (Flutter's single-select filter), standard More languages icon button; checked state and focus are owned by the SDK. No bespoke painted control. |
| Daily prompt, featured room, recap, empty state | Native `Card.filled` with SadaFM semantic container tones. Prompt action is filled, rotation is a lower-emphasis text action. |
| Room card | Native `Card.filled`; active membership uses `Card.outlined` with the Ocean outline. Language, headcount and topic are informational metadata, not filter buttons. Join is tonal, Return filled. The locked Expressive button implementation owns the pressed shape instead of a fixed pill override. |
| Known people and overflow | Native contextual menu and responsive Material modal sheet / wide dialog, with Cupertino sheet on iOS. Use native list tiles for known participants. |
| Create | Native 56dp `FloatingActionButton` in compact layouts; existing reduced-motion-aware Sada shape fallback is intentional because the locked SDK's default FAB shape is static. Retain the package's official elevation and state feedback. |
| Loading, refresh, errors | Native `LoadingIndicator` for initial and paged indeterminate waits on Android; Cupertino activity indicator on iOS, static label/icon under reduced motion. Refresh uses the existing adaptive refresh indicator, and failure keeps an inline retry. No fabricated progress. |

Color and typography come from `SadaTheme`; no new per-screen palette. Selected state has a check or explicit label, not only color. Keep native semantics, localized 48dp interactive targets, system text scaling, RTL and platform selection/navigation behavior. Material 3 Expressive connected button groups are not implemented as a custom clone when the locked package offers baseline segmented selection.

The native compact Rooms screen owns the **Create room** FAB. It preserves room-switch confirmation and is separate from scrollable room cards and the persistent player. The navigation shell still owns the compact web/desktop dock and wide navigation rail actions. The Rooms prompt and quiet-state recovery still open the same editable room form. The shell also owns the persistent in-room banner (mini-player). Its room title returns to the current session without rejoining, and its host avatar opens the confirmed current host's profile. Show the explicit joining, connected, reconnecting, disconnected or failed-audio cue and, when known, listening, microphone or host-muted state. Listeners have no microphone control; a host-muted speaker sees a disabled control. Unmute requires a connected session, fresh roster, confirmed stage membership and publication permission; an already-on microphone can be muted even during a connection or permission transition. Leave uses the existing confirmation and host-successor handoff. Keep the banner on tab and detail routes, and omit it on the active room itself because that screen already owns stage controls. Match the web player: the regular variant uses the lowest surface, a quiet outline and one elevation step; the compact Chats and keyboard variant uses the Ocean container with no shadow. The waveform uses a restrained Ocean wash in the regular variant, then a neutral tile in compact. The optional host avatar is separate from the title, as are the 48 dp mic and neutral Leave controls. At narrow widths and large text, omit decoration first, let the title use two lines and keep essential controls reachable. State transitions honor reduced motion; the banner itself does not pulse or loop. Discovery has no verified global search endpoint, complete Following room dataset or activity field in its room-list DTO, so those states are not presented as if authoritative. Pin and hide remain reversible, screen-local preferences.

The first learning language is the default; users can switch to All or choose another language in a native sheet. Discovery requests 20 rooms per language-scoped page and appends paired-cursor pages as the user approaches the end of the feed. The same language scopes the existing discovery SSE subscription. Refresh keeps loaded rows visible on failure, and language, scroll position and manual prompt rotation restore with the screen. An empty language result names the selected language and offers an All languages action. Loading, retry and live-status uncertainty stay visible. The searchable language sheet applies one verified server language at a time; the short language row stays visible under the app bar while browsing. The separate “Search loaded rooms” field filters titles, topics, hosts and languages in the current loaded directory only; it neither claims global results nor requests additional pages while typing. Query, mode and scroll position restore with the screen.

**All rooms** shows preferred rooms first and other loaded rooms below. **For you** narrows the feed to explicit learning languages; it is not a backend or social recommendation mode. Cards lead with the server title, then language and attendance. A distinct optional topic follows; the host and Join/Return share a row where they fit and stack at narrow widths or large text. Neutral room cards use small, explicit state cues and semantic accent colors; the daily prompt carries the expressive Ocean wash. They do not repeat a **Live** badge on an already-live feed or invent activity tags, people, follow state or recommendations. A scrolling feed holds its current card slots until scrolling settles; an ended card becomes unavailable immediately, and new cards wait for the next settled view. Outside active scrolling the feed preserves server order except for a temporary, screen-local pin choice; **Not interested** hides a room for the current screen state and offers Undo. Cards use two columns only when available content width reaches 600 dp.

Cards offer **Join** or **Return** according to the room/session state. When live-feed availability is uncertain, the card labels that uncertainty while Join remains available for the server-authorized route to validate. Joining starts the app-scoped voice connection muted; a different active room still requires the existing leave-and-switch flow. The card menu opens a native sheet for the known host and speakers, with links to their public profiles. The navigation shell owns the persistent active-room return control; the discovery feed does not repeat it.

The active-room header keeps the title and connection state in the app bar and wraps language, participant count and optional topic in a compact neutral layout. The local **Conversation**, **Activity** and **Comments** focus selector changes only presentation; realtime messages, activity events and speaking changes never change the selected focus. Conversation shows an adaptive speaker preview (up to two rows and eight speakers) and audience preview above a flexible, scrollable comments pane. A height budget reserves readable comment space rather than assigning fixed screen proportions. Small panes compact the stage and make the audience accessible through its sheet. The explicit See all speakers action reveals the rest without changing backend capacity or reordering speakers. Speaker tiles expose one named accessible action with the current microphone and speaking state. An active activity enters Conversation as a compact strip; it never changes focus automatically. Opening it explicitly switches only the local presentation to Activity, with a compact stage and space for the full, server-owned game. A visible return action and the existing tabs collapse the experience locally. Keep a simple poll inline when space permits, and use the explicit Activity view when needed. Only the host sees the Games launcher and the option to pick the next game. Everyone can still open and participate in a running activity. The host’s picker presents eligible types, with an editable room-topic shortcut for Hot Seat; it does not invent ready-made packs, starter answers, or new server types. Comments keeps the stage compact, collapses activity and gives the feed more room. Showing the full stage is an explicit action. Opening the keyboard preserves the selected room view and the draft. A compact, fixed stage remains visible whenever it fits; the comment list never expands just because typing began. Editing an activity field keeps the game open instead of collapsing it on keyboard appearance; the screen shell supplies keyboard state because `Scaffold` removes view insets from its body. The room content scrolls behind fixed participation controls and a composer that moves above the keyboard, hides secondary reactions while focused and keeps its draft until the server confirms the comment. Tapping a participant opens a native quick profile sheet. Speaking state comes from LiveKit participant events; the audience uses a compact horizontal preview with a paginated full list, and moderation remains role-gated. The dock keeps one primary participation action next to reaction and audio output when space allows. Secondary stage controls live in More. A regular invitation gets an inline Coral card with Join and Decline, hides the duplicate dock button, and shows the full-stage state only when no seat is available. The typing layout keeps the compact Join control and Decline in More. Micro-Mic keeps its separate timed flow. Stage membership and LiveKit publication permission determine mic eligibility. A listening manager joins an available seat directly with a named, icon-only Ocean up arrow and never enters the hand queue; the dock shows Stage is full when no seat is available. While on stage, the mic is anchored at the physical right edge and the non-host’s Back to audience action is separated on the left. The down arrow releases the seat without leaving the room or discarding the draft. Compact live controls keep this action in More when it would crowd the composer. The host retains their seat according to the server rule. In the room header, the leading chevron minimizes the room and keeps audio active. Leave room lives in More and stays separate from Minimize. Switching rooms asks the user to confirm leaving; hosts then use the existing successor-selection flow before the next room connects.

### Room comments

Comments are a continuous social feed. Quiet tonal bubbles group ordinary text, with the leading corner following reading direction and a tighter seam for continued comments. Linked replies and the reply composer use Ocean; the correction card keeps its Iris learning cue. More, reply links and Send use the shared pressed-shape tokens without moving their 48 dp targets; Reduce Motion holds their resting geometry. Consecutive comments from the same author keep each message independently addressable while reducing repeated identity details. Conversation and Activity show bounded recent previews; Comments gives the lazy feed the remaining room and opens at the latest message. Reading older messages preserves the current offset and surfaces a shortcut when new messages arrive. The shared `RoomComments` widget owns compact and expanded rendering. The Scaffold resizes once for the keyboard. The fixed composer keeps the room-specific draft, selection, reply target and mention spans. Narrow or large-text layouts keep the message field usable by moving tools below it; a short typing viewport compacts the reply and scrolls multiline text within the field. On iOS the comment field uses platform text selection and a finger drag on the feed dismisses the keyboard. Android keeps the keyboard open when scrolling; Back dismisses it before it changes the room or closes reactions. Enter makes a new line; Ctrl+Enter or Cmd+Enter sends only committed text. A completed tap on the room background dismisses the keyboard without discarding a draft; selecting text and tapping a control do not trigger that background action. The labeled keyboard button and Escape remain alternatives. Tapping outside an active correction hides the keyboard before a further dismissal can close the editor.

The composer posts the verified `TEXT`, `CORRECTION` and `GIF` comment DTOs. Text uses the service's 500-character limit; replies use the supported `replyTo` field. Type `@` to choose a speaker or listener from this room; no redundant mention button. The picker sits next to the input, below any reply preview. GIF and reactions make room while choosing a mention and return afterward. At bare @, prioritize the person being replied to, then recent commenters who are still in the room. Typed name and handle matches take priority, and duplicate names show handles where available. In larger live rooms, two or more typed characters trigger debounced room-only search in the same row; page its results without opening a sheet. More listeners is still available for browsing and as a fallback on older servers. Only a selected participant becomes a tonal @mention using the existing UTF-16 ranges (up to 10 per comment); typed @text stays plain. The demo uses its own room roster and never sends notifications. Corrections in rooms and chats share a learning card that marks only changed words and keeps the optional tip inside. Room corrections open on a plain Iris editor seeded with the original sentence, show the word diff only after a change, reveal the optional tip only when requested, and retain a failed draft. They post as linked suggestions without rewriting the original. The action sheet exposes only current service capabilities: reactions, copy, reply, correction, translation, and role-authorized pin, mute and delete. Tap the excerpt itself to scroll within the current comment feed and highlight the original briefly, without a sheet or a history request. The quote has a named jump action for assistive technology. Show unavailable context without a dead control and use a media label rather than a GIF URL. The client reconciles an ambiguous text-send response against the refreshed room snapshot before retaining a retryable draft, which avoids a duplicate send when the service accepted the comment but its response was lost.

Tapping a participant's avatar or name opens the existing quick profile. A 48 dp More button, long-press, or the **Comment actions** screen-reader action opens the same anchored menu. All controls remain reachable without swiping. Comment semantics include the author's name, role, localized time and readable message content while keeping child controls independently focusable. The selected row remains recognizable under a restrained scrim. The menu stays inside the safe keyboard viewport and scrolls so small screens and enlarged text can reach every available action. Swipe toward the logical trailing edge replies by following the finger, giving one selection haptic at the threshold and returning the row to rest after release. The gesture reverses in RTL and ignores the system back-gesture edges. Reply is also available in the action sheet; selecting it retains the room draft and focuses the composer. Vertical list scrolling, system Back, and platform text/keyboard behavior remain native.

GIF search uses the existing KLIPY API with a build-time `KLIPY_API_KEY`, debounced queries, the service's medium content filter and HTTPS renditions from `static.klipy.com`; the control is hidden when no key is configured. The voice service returns only its latest 50 comments and currently has no older-comment cursor. Its translation operation currently returns `UNAVAILABLE`, so the UI reports that state rather than inventing translated content. No report operation exists in the verified contract and no report control is shown. Realtime comment snapshots continue to use the room's existing chat event; the comments feed does not add polling.

### Create a room

The shell action, discovery prompt and quiet-state recovery open one native Create Room sheet. It keeps the editable room title distinct from the optional room topic, pre-fills discovery context without opening the keyboard, and preserves the title while either exchange language changes. The language exchange has separate **I want to practise** and **For speakers of** roles. The two native FilledButton.tonal language actions use Ocean and Coral roles and show the selected language code and full name with a visible expand affordance; these multiline controls use the 16 dp resting shape and 12 dp pressed shape rather than a full pill, keeping the primary Open room pill and circular Swap unchanged; a centered native filled icon button swaps the languages. The pairing summary makes the exchange explicit. Swapping moves the values atomically while role colours stay fixed. The title field opens one reviewed conversation starter at a time on demand; **Use as room title** applies it explicitly, and the selected state says that it is the room title. A starter never overwrites the room topic. The room topic and stage-seat selector stay collapsed until requested, with **Just chatting** and eight host-inclusive stage seats as defaults. Inside the native filled settings card, a ListTile expands the form. Stage seats uses the locked SDK single-select SegmentedButton for 8, 10 and 12 with native checked/focus/state feedback, 48dp targets and a vertical variant for large text; RTL is mirrored horizontally and remains ascending vertically. Reduce Motion removes its selection animation. Topic uses native ChoiceChip, a visible native checkmark and the same selected pill/unselected small corners as discovery. The Ocean Open room action stays separate. The sheet scrolls within the available height, moves its primary action above the keyboard and uses a full-screen layout for short windows or enlarged text. Profile-load and create failures retain the user's draft.

The shared language picker uses a native modal bottom sheet on normal compact windows, a full-screen route for short or enlarged compact windows, and one constrained dialog on wider windows. Native SearchBar and ListTile selection own focus, tap semantics and selected feedback; flags are decorative. It keeps the originating form mounted, selects and returns immediately, and groups profile languages before the alphabetical catalogue. Search covers display names, native names, aliases and codes, with Latin accent folding and Arabic mark normalization. Recent languages are omitted because no local recent-language preference exists. Language selection never starts room creation.

Room creation reuses the app-scoped `LiveVoice` session and existing server-authoritative flow. The verified `POST /api/v1/voice-rooms` request supports `title` (required, max 80), optional `topic` (max 255), `targetLanguage` (practice language), `nativeLanguage` (speaker-language role) and optional `maxStageSeats` (2–12, including the host, default 8). Flutter room creation limits its selector to 8, 10, and 12 and sends the selected topic and seat count with the title and both language roles. Topic is free text in this contract; there is no fixed create-topic catalogue. Visibility and initial activity are not supported, and form submission does not publish the host microphone. No endpoint, dependency or server business rule changed.

## People directory and social discovery

The native People directory follows the web header rhythm: title, a full-width native segmented For you / Explore control, Material search beside its filter action, then the active language filters and results. The preview and production share the same header. For mobile, omit Connections from the directory controls; Following and Followers remain reachable from Profile. Native selection owns checked state, focus semantics and feedback; no hand-painted sliding indicator. Measure localized labels before choosing horizontal or vertical segments, disable selection animation for reduced motion, and use a shorter localized search hint at large text. Typing a name or username opens Explore, retaining the selected language filters. Keep applied filters visible and individually removable while searching. Search all people clears the language filters explicitly without changing the query. One modal presents both language roles, preserves uncommitted changes as a draft and applies them atomically. Compact windows use a scrollable sheet; wider windows use a dialog with the same controls. Large groups open the shared language search within that same surface. Both filter roles use Ocean selection/checkmarks for consistency. Ocean and Lavender group surfaces distinguish speaking and learning; applied learning-language chips use Lavender. The compact sheet covers the tabs so browsing cannot switch underneath its draft. Applied language chips are individually removable. The production screen retains its Explore query and each mode’s scroll position; the existing Profile connection routes are unchanged. People cards and rows share a readable profile target and explicit spoken/learning language labels in Ocean and Lavender. Show at most one service-supplied shared interest or objective in For you; the public profile retains the full explanation. Discovery rows show one Say hi or Message action, using known inbox data when available and resolving the thread only on tap. Do not send automatically. Follow, relationship details and confirmed Join room actions remain on profiles and existing connection routes; only confirmed live presence gets a cue in discovery. Use native ListTile profile targets with independent social actions inside connected tonal rows, a lazy live list and adaptive pull-to-refresh. At 600 dp of available content, matches in both preview and signed-in may use two independently rounded columns; large text and Explore use one column. Stack actions when text or width requires it. Do not introduce swipe-only navigation or competing back/scroll gestures.

Settings uses connected, full-row targets, native controls and tonal theme choices. Restoring defaults requires a native confirmation and cancellation performs no request. Preserve the existing accessibility, preferences, account confirmation and authentication contracts; do not expose unimplemented web-only settings.


The live People tab follows the Angular mobile journey: **For you** matchmaking, **Explore**, name or username search, and profile-driven language filters. Matchmaking uses `/users/matchmaking`; Explore uses `/users/explore`; both pass their supported language criteria to the user service. Explore search uses `/users/explore` after two characters with the query, language filters and cursor together. The room invite sheet retains its existing `/users/search` behavior. Match reasons, language lists, follow state and live-room presence come from service responses; do not score, recommend or synthesize people locally.

### Official Material 3 component mapping (People)

The [Material 3 Flutter guide](https://m3.material.io/develop/flutter), [component catalog](https://m3.material.io/components/) and locked Flutter-team package are the implementation reference. Apply each component by function, not decorative shape.

| Surface or interaction | Installed implementation |
|---|---|
| For you / Explore | Native `SegmentedButton<String>` on Android; Cupertino sliding segmented control on iOS. Use the static native selection fallback for Reduce Motion or when the labels must stack. Keep only the two actual modes. The locked Material package does not offer the new connected button group; do not simulate it with a custom selection controller. |
| Search and filters | Android themed native `SearchBar`; iOS native Cupertino text input, localized system selection, 48dp Clear and filter press controls. Native `Badge.count` when filters are applied. The filter opens an editor, not a toggle. |
| Quick and draft languages | Native single-select `ChoiceChip` with a visible checkmark and selected/unselected shapes, matching Rooms. Spoken selects Ocean, learning selects Lavender; role panels use quiet matching semantic filled containers; removable applied criteria use native `InputChip`. |
| People rows / grid | Native `ListTile` as the profile target, an independent native Say hi/Message action and `Card.filled` containers. Connected row geometry is the documented app fallback for segmented Expressive lists; the medium grid uses independent rounded cards. |
| Info, filter, live alerts | Native adaptive information dialog, Material modal sheet / Cupertino sheet / wide dialog for both language drafts, shared searchable language picker and adaptive switch for live notifications; existing contextual menu and destructive confirmation remain. |
| Loading, empty, retry | Shared native Expressive loading indicator for short indeterminate waits on Android, Cupertino indicator on iOS, static alternative under reduced motion; existing adaptive refresh and explicit retry/empty actions. |

Use `SadaTheme` roles, the platform's text selection and navigation, 48dp touch targets, nonlinear text scaling and RTL. Preserve the existing query, filters, room presence, match explanations, profile links and messaging permissions. Do not copy new Compose-only component implementations or add a UI kit just to approximate their appearance.

### Public profiles opened from People

Open a normal native detail route and paint the known avatar, name and language roles immediately from the selected row. Do not show social actions or a room until the server confirms the profile and visibility. Load room presence independently so it cannot hold up the identity or actions. Back preserves the originating browse mode, search, filters and scroll, without reopening the keyboard.

Frame public identity in a native filled card with a clear name and compact, explicitly labeled Ocean and Lavender language text. Read-only language information is not a selectable filter. Make Say hi or Message the primary profile action and leave Follow or Following secondary. Use already-known threads for the Message label; no lookup per person while browsing and no automatic send. On regular widths the greeting and follow actions form a logical-direction connected pair with softer inner corners. Say hi uses a wave; an existing thread uses the message icon. A quick press changes shape without shifting layout. The action row stacks into independent pills at extra-compact widths or enlarged text. Share uses an Ocean tonal icon, More a quieter surface, and menu motion and press morphing honor Reduce Motion. Following groups Live alerts and Unfollow in a compact Material bottom sheet on Android or a Cupertino action sheet on iOS; wider windows keep the anchored menu. Following is an outlined native button with a visible boundary. Live alerts uses the same scrollable preference editor and adaptive switch in both preview and signed-in; a wide window uses a dialog. In the app bar, Share uses the native iOS sheet; Android groups native Share and Copy link under the same trigger. More contains only Block for other people, with a separate confirmation. A confirmed live room sits directly below identity and actions in a Coral filled card; an outlined Join action stays distinct on the Coral container and secondary to contact, a filled Return action reopens the current session, and an ended room removes the card. Use native ListTile inside filled Ocean/Lavender cards for read-only languages, with explicit spoken/learning roles and server-supplied proficiency labels instead of decorative progress bars. Keep a flat bio and conversation section, and one server-supplied reason to talk rather than a compatibility percentage.

**Remaining People component mapping.** Use native Material [secondary tabs](https://m3.material.io/components/tabs) for Followers / Following as related destinations, not a bespoke selector. Preserve tapping and preview's existing native swipe between TabBarView pages; live continues to load only its chosen list. Keep the same native list row and filled card geometry as discovery. Blocked people are read-only native list rows with a separate Unblock action that stacks on narrow/large-text windows, not a link to a blocked profile. Use native SearchBar theming, localized metadata, and the same visual component for preview and live. Weekly availability's noninteractive calendar summary remains a custom information layout, contained by a filled Card, with a real button to access its scrollable day details. Existing native Chip interests and native context/confirmation controls already satisfy their component purpose. No new API or dependency is required.

**After Say hi.** Open the regular conversation with an inline Ocean welcome next to the composer only when a matching entry and server-confirmed empty conversation make it a new greeting. Offer an editable general starter and, when saved languages overlap, one language-specific starter. Begin with the keyboard closed; choosing a starter focuses the composer without sending, and never overwrites an existing draft. Use one expressive writing dock for outgoing requests: the context line sits inside the tonal surface above the inset text field, while the trailing 48 dp arrow is labelled **Send request** for assistive technology. The icon leaves the width for the draft, mirrors in RTL, and stays reachable above the keyboard. Acknowledge the request only from confirmed message data. Existing chats, message-request restrictions, return navigation, and room audio stay unchanged. Use the Coral wave on the Ocean welcome, Lavender for the language starter, and edit affordances rather than send arrows. The unsent request cue is neutral; a confirmed request gets a positive check and explicit text. The welcome enters briefly without shifting layout and appears immediately with Reduce Motion.

**Offline demo parity.** The People row, full profile route, connected actions, live-room card, language tiles, conversation details, and expressive Say hi welcome use the same presentation as the signed-in journey. Demo contacts with history show Message; other contacts offer Say hi with an empty composer and the same editable starters. Follows, safety, live-alert toggles, rooms and messages are local fixtures. Label the demo clearly, say that a saved request was not sent, and explain that fixture profiles don’t have shareable public links.

## Notifications inbox

Demo and authenticated Alerts use the same inbox layout. A confirmed active room has a single join or return action; an unverified invite checks first, and an ended or unavailable room has no Join action. Comment alerts open the room, not a specific comment. Category clearing names the scope and applies server-side to older pages too. Pull to refresh starts again at the newest alerts. Quiet hours suppress new bell alerts rather than delaying them for later delivery.

Keep filters visible above longer lists. In short windows or with enlarged type, let filters scroll with the inbox. Each category remembers its own scroll position. When a loaded page has no matches but earlier alerts remain, offer to load them before showing a final empty state.

The production inbox uses the mobile-web categories **All**, **Unread**, **Rooms** and **Social**. It filters already loaded cursor pages locally because the verified GET contract has no category parameter; history clearing uses the server's existing filter parameter. Rows expose the actor, event, time and read state with contextual profile/deep-link, mark-read and remove actions. Empty states lead to a relevant next action, while load, pagination, request failure and SSE recovery remain visible. Notification preferences continue to use Settings. The Device notifications row is separate from server-side alert category preferences. Explicit opt-in uses the platform permission dialog; unconfigured builds show an unavailable explanation, waiting/retry and denied states never imply delivery. Use the native switch, local status text and a settings recovery action. Separate the device's OS permission from the account's private-message and message-request alert switches; disable the request switch when its parent is off without changing the stored request setting. Foreground SSE avoids duplicate alerts. A normal remote tap opens the authenticated inbox; an account-scoped DM tap opens its authorized thread. The companion user-service draft PR #35 adds generic OS-visible native DM alerts without private previews; existing browser data-only alerts remain unchanged. Actual background delivery remains a platform release gate.

### Material 3 component contract (Notifications)

- Follow [Material 3 list specifications](https://m3.material.io/components/lists/specs) and habitually use native Flutter `ListTile` for the actor, title, supporting text, time and trailing actions. Keep the existing segmented outer shapes and neutral/read versus Ocean/unread surfaces. Confirmed live invitations retain their expressive container and filled Join/Return action. Successful comment alerts use the whole list item as the link to the currently available room, with an inline arrow and Open room label; the same event is not represented by another button.
- [Chips](https://m3.material.io/components/chips/accessibility): use single-select `ChoiceChip` with a checkmark and primary container for the chosen category, outline-role border and small rounded corners for other categories. Wrap instead of shrinking text. Keep the existing per-category scroll position and pinned/scrolling behavior.
- [Badges](https://m3.material.io/components/badges/specs): an unread dot uses the native `Badge` on a consistent 48dp leading slot; the item also exposes Unread semantics and title emphasis. The event mark remains separate. Use time for today/yesterday, date for earlier (the day heading already supplies context).
- [List accessibility](https://m3.material.io/components/lists/accessibility): swipe-reveal is not provided as an Expressive Flutter list variant. Retain the app's existing gesture with its confirmation and edge protections rather than silently mapping it to immediate `Dismissible` deletion. Long press and the trailing native anchored menu expose the same permitted actions, with keyboard focus and Back support.
- Use native `Card.filled` for expandable digests and recoverable error notices; keep the existing `ExpansionTile`, buttons, and server-derived grouping. [Loading](https://m3.material.io/components/loading-indicator/guidelines) uses SadaLoadingIndicator (Expressive on Android, Cupertino on iOS) with an accessible name and a static Reduced Motion equivalent; incremental loading uses a labeled linear indicator or the same static equivalent. Never hide loaded alerts during recovery.
- The signed-in overflow opens notification preferences directly. The local preview does not advertise unavailable account settings. Device push preferences already use `SwitchListTile.adaptive` with explicit permission, retry, and unavailable states. No server or OS permission contract changes.
- Reference implementation: [Material 3 for Flutter](https://m3.material.io/develop/flutter), [Flutter automatic platform adaptations](https://docs.flutter.dev/ui/adaptive-responsive/platform-adaptations), and Apple’s [context menu](https://developer.apple.com/design/human-interface-guidelines/context-menus) and [notification](https://developer.apple.com/design/human-interface-guidelines/notifications) guidance for direct navigation and clearly separated destructive actions. Flutter-native controls are not a claim of direct UIKit/Android view rendering or physical device accessibility certification.

### Expressive attention and continuity

Apply the five techniques from [Google Design's Expressive UX research](https://design.google/library/expressive-material-design-google-research), not a new decorative style. The research supports directing attention with size, shape, color, motion and containment while retaining familiar list interactions; it does not establish a measured usability improvement for SadaFM.

- **Color and shape:** a verified joinable room uses solid paired Coral container/ink and the shared asymmetric expressive surface. Joining or returning to the current voice session uses Ocean primary-container/ink; historical and unavailable rooms return to quiet segmented surfaces. Unread remains independent (badge and typography), and deletion retains the error role. Use the same Coral fan event mark in collapsed room digests and individual rows. Never color an unverified invitation as live.
- **Size:** use the installed Material team's Expressive `FilledButton` medium size and round shape variant for Join/Return (56dp minimum), with native pressed-shape behavior; Check room is a separate tonal action, not an implied join. The toolbar's native filled-tonal mark-all-read icon has a 48dp target and localized tooltip; keep destructive clearing in the overflow. Avoid duplicating the read action. The existing snapshot-bounded read behavior remains server-authoritative.
- **Containment and motion:** digest summaries are native `ExpansionTile` in filled Cards; when exactly one verified room is actionable, a collapsed tonal shortcut provides direct access. The shortcut leaves the layout and semantics when the actual room row expands; a native size transition prevents abrupt spacing changes. Align shortcuts and expanded action rows to the same content edge. Native list/swipe shape changes acknowledge touch; the existing shared swipe reveal uses Material's expressive fast spatial spring, while native expansion uses the shared animation tokens. Respect reduced motion for button morph, availability arrival effect and expansion; do not loop or animate idle notifications.
- See [M3 Expressive buttons](https://m3.material.io/components/buttons/overview), [segmented lists](https://m3.material.io/components/lists/guidelines), [Motion](https://m3.material.io/styles/motion), [Flutter development](https://m3.material.io/develop/flutter), Apple [toolbar](https://developer.apple.com/design/human-interface-guidelines/toolbars) and [motion](https://developer.apple.com/design/human-interface-guidelines/motion) guidance. Preserve keyboard focus, 48dp targets, RTL, nonlinear text scaling and explicit actions available without a swipe.

### Notification delivery preferences

Use [Material 3 list anatomy and selection controls](https://m3.material.io/components/lists/guidelines), [chips](https://m3.material.io/components/chips/guidelines), [time pickers](https://m3.material.io/components/time-pickers/), [Flutter adaptive switches](https://api.flutter.dev/flutter/material/SwitchListTile/SwitchListTile.adaptive.html), and [Apple pickers](https://developer.apple.com/design/human-interface-guidelines/pickers). Keep independent preferences in native filled Cards with separate switch rows. The switch, not a large colored tile, signals each on/off state; an Android on-state check provides a second visual cue while iOS uses the adaptive switch. Preserve the saved child value and explanatory text when private messages are off. A disabled device's information must remain readable independent of the dimmed switch. Device registration status is announced; Retry and Open device settings are native text buttons with descriptive icons. No change to permission or delivery contracts.

For Quiet hours, three native single-select preset chips show the actual draft's matching preset with a checkmark, pill shape and Ocean tone. Custom values do not pretend to select a preset. Start/End are equal-size connected tonal buttons with clock icons and native ink/focus, vertically stacked for narrow or enlarged-text layouts. Android opens the native time dialog with a localized field title and keyboard-input alternative; iOS retains the native Cupertino wheel and Apply/Cancel. The timezone remains pinned to a saved schedule or the actual device result for a new schedule. Changes are local until Save; a failed or unavailable timezone never authorizes a write. Native labeled progress and a static Reduced Motion alternative show pending work without erasing draft values. This is Flutter-adaptive behavior, not a guarantee of platform-view rendering or physical device delivery.

The per-person Live alerts sheet uses the same adaptive switch/card in demo and authenticated paths. Keep the confirmed state visible after a failed write only if a read can verify it; show a read-only retry action while the current value is unknown, rather than treating a lost response as a successful change. A successful recheck never issues another PATCH. Keep the existing phone sheet/wide dialog and close action.


## Account profile

Keep owner identity, social counts and editing actions together. Each count opens the corresponding list. Place language roles below the identity at larger type sizes. Keep proficiency beside a single language on wider rows and move it below the name when space is limited.

The production Profile tab follows the Angular mobile overview order: identity and editing, server follower/following counts, an active-room return action when joined, editable languages, conversation details, achievements and member-since context. A compact completion prompt appears only when the profile has neither a bio nor conversation interests/objectives. Counts and membership date come from `GET /users/me`; keep those values when a profile mutation response omits summary fields. The screen container handles routing and upload actions, while `AccountProfileView` receives the profile and callbacks. Do not calculate social counts or profile progress locally.

### Official Material 3 component mapping

Follow [Material 3 for Flutter](https://m3.material.io/develop/flutter), the [Material 3 component guidelines](https://m3.material.io/), [Expressive Design research](https://design.google/library/expressive-material-design-google-research), and [Apple HIG sheets](https://developer.apple.com/design/human-interface-guidelines/sheets). Use actual installed components and Ocean & Coral roles rather than imposing a decorative shape on every control.

- Native filled cards contain identity, biography, related form fields, achievements and Notebook entries. Connected social count actions are separate native tonal buttons, not a single toggle; the locked SDK does not yet expose the expressive connected ButtonGroup. Edit, Save and confirmed Return to room use Medium/Round expressive filled buttons with a 56dp minimum; availability and learning actions use Lavender. Coral indicates a confirmed live room, not preview data.
- Native ListTile conveys each spoken or learning language, with a matching CircleAvatar and actual proficiency label. Only editable rows expose a management affordance. Native adaptive RadioGroup/RadioListTile shows one level at a time; Remove is explicitly destructive. Adding a language uses an extra-small expressive tonal button with a 48dp target rather than an assist chip.
- Use checked native FilterChip for independent goals/interests, ChoiceChip for exclusive presets and filters, and small tonal buttons with visible selected checkmarks for availability slots. Preserve all existing choices until explicitly saved. The owner edit form uses native input decorations, the shared platform selection menu and actual username validation with accessible status.
- On iOS, use Cupertino sheet presentation for the restorable authenticated editor and selection sheets, native Close/Cancel and a keyboard-safe pinned Save. Disable swipe dismissal of the editor to protect drafts. Android uses Material modal sheets. Preserve explicit cancellation, restoration, validation and API contracts. Achievements use native determinate progress; Notebook uses the native SearchBar with clear, adaptive editing and actual review controls.
- Preserve semantic labels, 48dp minimum targets, nonlinear system text scaling, wrapping/stacking and Arabic RTL. Use matching on-container colors in light/dark/high-contrast themes and disable decorative selection or shape transitions under Reduce Motion.

Keep the screen's Riverpod container responsible for query, pagination, follow/block operations and restoration. `MemberDirectoryView` and `MemberDirectoryItem` receive server-backed values and callbacks. Use calm, compact tonal rows for discovery and connection lists. Keep language filters in a native bottom sheet, show quick spoken-language chips only when they help matchmaking, and preserve clear loading, empty, retry and no-learning-language states. At wide content widths, match cards may form two columns while Explore remains a single list.

## Settings

On compact screens, group categories by experience and account. Show the current theme and app language on Appearance and expose optional categories only when the server supports them. Larger windows keep expandable sections. Use the same mini room-and-dock theme samples in preview and signed-in settings, switching to full-width labeled actions when text needs room.

Separate Messaging, Rooms & people and Delivery controls with tonal headings and familiar icons. Use full-row native switches and radios; switches communicate their own confirmed state, while exclusive choices use Ocean selection and skip decorative animation under Reduce Motion. A disabled parent preserves the stored child choice. The Quiet hours sheet pairs editable start and end times like connected controls, stacking them when text or width requires it. Presets stay a separate choice. Voice feedback stays one compact group; Activities uses a wrapping Iris chip group shown only when personalization is on. Privacy keeps the active room-invite policy visible and the future messaging preference secondary. Account groups public links separately and places Delete account on its own destructive row, with the same confirmation and active-room guard. Keep progress under the app bar and show failed writes in a snackbar. Offer retry directly on the index when loading preferences fails.

### Official Material 3 Expressive and platform mapping

Use [Material 3 for Flutter](https://m3.material.io/develop/flutter), [Material lists](https://m3.material.io/components/lists/guidelines), [Material chips](https://m3.material.io/components/chips/guidelines), [Google Expressive Design research](https://design.google/library/expressive-material-design-google-research), and [Apple Settings](https://developer.apple.com/design/human-interface-guidelines/settings), [toggles](https://developer.apple.com/design/human-interface-guidelines/toggles) and [pickers](https://developer.apple.com/design/human-interface-guidelines/pickers).

- Use connected native ListTile destinations with compact 56–64dp rows, one appearance preview, and explicit current values. Retain the single shared route tree; use the Cupertino navigation bar and back interaction on iOS, Material top app bar on Android. At large system text, iOS allocates a separate measured title row instead of capping type size.
- In Appearance, Android retains native Medium tonal theme previews and checked ChoiceChips. iOS presents the same theme samples and language choices with adaptive RadioGroup / RadioListTile checkmarks. Ocean indicates theme selection, Lavender indicates language selection. Only a genuinely changed value triggers a write.
- All independent preferences use the native adaptive SwitchListTile; the switch alone indicates on/off. Retain disabled child state and readable explanations. Exclusive privacy choices use adaptive radios with a selected shape and an iOS checkmark; explicit activity choices use native FilterChip with checked, rounded selected shape and smaller unselected corners. Selected container and icon roles use paired Ocean, Coral or Lavender tokens. Reduced Motion suppresses selection and expansion effects.
- Quiet hours on iOS uses the native Cupertino sheet and existing wheel, with one explicit Cancel and save protection; Android keeps a Material sheet and time picker. Save is a Medium/Round Expressive filled button with a 56dp minimum. Preserve timezone, schedule validation, stored parent/child preferences and exact API payloads. Account deletion stays separate from ordinary settings, with the original adaptive confirmation and an active-room recheck before mutation. No additional backend or simulated controls in preview.

### Public app information

Make the published privacy policy available before sign-in and from Settings.
Group it with About in Settings, use the system browser, and provide a copy-link
fallback if the browser cannot open. Do not transmit account or session data
with these links or use them as a substitute for in-app account deletion.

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

Use `go_router`, the platform tabs described above for compact windows, and `NavigationRail` at 700 dp and wider. `SadaWindowMode` maps the current window to compact (<600 dp), medium (600–839 dp) or expanded (840 dp and wider); individual components still use their local constraints. Other shared breakpoints are 360 dp for extra-compact padding and 700 dp for the navigation rail. These are window thresholds, not device categories. Keep screens scrollable, content width constrained to 840 dp on wide windows and native sheets keyboard-aware. Dismiss page keyboards on drag. In expanded active rooms, stage and activity occupy one pane while comments use the other; both layouts consume the same app-scoped `LiveVoice`, and the fixed composer retains its controller and draft across resizing. Persist the expanded/collapsed state of room sections with room-scoped `PageStorageKey`s. When a voice room remains active, place its return control directly above compact bottom navigation and at the bottom of the content column beside a wide navigation rail; keep it on detail routes until the user returns to the room. The app selects one foldable sub-screen because current routes have no dual-pane interaction; follow RTL when choosing the pane. Respect safe areas, orientation changes, keyboard insets and the full system nonlinear `TextScaler` without clamping.

## Android and iOS adaptations

Keep one Ocean & Coral identity, one feature tree and one source of truth for room, people and account state. Use Material 3 navigation on Android. On iOS, use the Flutter team's `CupertinoTabBar` for compact global navigation, with the same destinations and shared `StatefulShellRoute.indexedStack` branches. At 700 dp and wider, use the existing navigation rail so five primary destinations remain reachable beside the content. Discovery changes from one column to two columns at 600 dp of available content width; the room model, tile action and provider remain shared.

Use `showAdaptiveDialog` with `AlertDialog.adaptive` for confirmations. Render destructive actions with the platform's destructive treatment and require confirmation only for irreversible or privacy-sensitive operations. Keep platform transitions and interactive back gestures on Flutter/go_router defaults; don't add a custom horizontal gesture that competes with iOS back. The Cupertino fallback is Flutter-rendered; only the capability-gated tab bar uses stock UIKit. Do not paint glass effects onto the SadaFM content layer.

Flutter's bundled `material_ui` implementation uses the Flutter team's `cupertino_ui` package for adaptive Material controls. Keep the matching Cupertino localization delegate in `AppLocalizations.localizationsDelegates`; adding a Flutter SDK Cupertino widget without its matching delegate can crash when it builds. The two packages are pinned by the lockfile and documented as a compatible pair.

The voice-room preview and signed-in composer use 15 sp on iOS and 14 sp on Android, before system scaling. Core iOS dock actions use Cupertino press feedback; Android retains Material states. The muted/live icon and accessible state agree, the stage mic stays on the right, and the 36 dp painted circle still has a 48 dp target. On a narrow signed-in room, the More sheet exposes Hide keyboard without clearing the draft.

For adaptive content, make layout decisions from current available width, not device names or orientation. Use 600 dp as the compact-to-medium reference for room discovery, keep the 700 dp rail threshold as an app-specific fit decision, and retain the 840 dp content cap. Keep background content edge-to-edge only where platform system insets protect touch targets and text. Confirm status and navigation bar contrast under gesture and three-button navigation on a built Android target before release.

`docs/PLATFORM_READINESS.md` records the code audit, actual device/tool availability, policy dependencies and verification still outstanding. Its audit is not a store-compliance declaration. In particular, in-app account deletion does not supply Google Play's required external request resource; the client currently has no user-report flow or report API; and server-sent in-app alerts are not APNs/FCM delivery. Keep these blocked on the real backend and store-owner inputs instead of adding simulated controls.

Use `EdgeInsetsDirectional`, directional alignment and localized `MaterialApp` labels. Support English, French and Arabic, including RTL layout and mixed-direction message content. Do not reverse the text direction of a message just because the surrounding interface is RTL. Do not use flags as language identifiers.

Keep native widget semantics and Flutter's reading-order focus traversal. Give icon-only actions a localized tooltip, retain readable status labels, avoid color-only state and keep touch targets at least 48 dp. Avatars are decorative when adjacent text already names the person. Use live regions for meaningful room join/reconnect/disconnect states and targeted invitations; do not announce each speaking change, reaction or timer tick. `SadaMotion` checks both Android's remove-animations setting and iOS Reduce Motion. Use scaled font metrics for responsive composition; never cap system text or shrink text to force a layout. Let `MaterialApp` select centralized high-contrast themes from system accessibility settings. Test Android and iOS tap-target guidelines, semantic labels, text contrast, high contrast, keyboard focus, 320 dp width, 200% text, landscape, keyboard insets, dark mode and Arabic RTL. Widget guideline results are not a VoiceOver/TalkBack certification; record manual device checks separately.

Message actions use a minimum 48 dp interactive area even when the glyph, quote or correction is visually compact. Expose one accessible author-details target when an avatar and name lead to the same profile. Let long names, correction actions and reply previews wrap with system text scaling. Opening an original message must not replace or clear the current draft.

## Architecture and ownership

Keep the feature-first layout, Riverpod state and `go_router`. Screens watch providers and coordinate navigation; reusable feature widgets receive typed data and callbacks. `MemberIdentityHeader` is shared by the owner and public profile. Cross-feature primitives stay in `lib/design_system`; domain views stay in their feature. Do not add a generic widget framework or another state layer.

The server remains authoritative for authorization, matching, room membership, activity state, scores, achievements, notification state and persistent preferences. Keep demo fixtures and private-chat previews separate from the native production routes; native Chats uses the verified authenticated DM contract. UI changes must not change service contracts or promote a demo state to production.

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

### Web redesign alignment sources

- [SadaFM web redesign branch](https://github.com/Melkabli05/SadaFM-frontend/tree/design/expressive-state-cues)
- [Google Design: Google in the AI Era](https://design.google/library/google-ai-era-visual-identity)
- [Google Design: Researching Material 3 Expressive](https://design.google/library/expressive-material-design-google-research)
- [Flutter adaptive and responsive design](https://docs.flutter.dev/ui/adaptive-responsive)
- [Flutter platform adaptations](https://docs.flutter.dev/ui/adaptive-responsive/platform-adaptations)

### Quick Quiz setup and progress

Offer a small ready-made selection for the room's practice language with one
start action. Keep writing a quiz available in the same sheet. Start with one
question, add or remove rounds as needed, and preserve the draft when switching
between ready-made and custom setup. Keep a separate local form draft for each activity type during setup, including its chosen pack, entered options and word-chain draft. Using a room topic requires confirmation before replacing a different typed prompt. Retain drafts during reconnection or an eligibility change; disable Start and explain why until the current server snapshot permits the selected type again. Show inline native progress while a start is pending. If there are no verified packs in the
room's language, show custom entry directly rather than substituting another
language. During a chain, show the server's current and total question counts
without duplicating scores or exposing answers before reveal. Flag quizzes show
one compact bundled flag beside the question. Use non-spoiling accessibility
text and do not let an unavailable flag appear as a normal answerable round.

### Live room standings

The web redesign's standings presentation is adapted for native windows: a docked
Material bottom sheet on compact screens, and a constrained dialog on medium and
expanded screens. The header and mode tabs stay visible while scores scroll.
Use the live joined-room snapshot's `engagement.gamification` (overall leaderboard
and ranked player statistics) directly. Show only authoritative ranks and points,
including ties; use the current participant's local identity and the existing
room roster for display names. Unresolved identities use the localized participant
label. The active room session and audio continue uninterrupted; changing rooms
dismisses the surface. A stale connection is labelled with the last available
standings. No podium, invented award, score calculation, extra server request or
sound effect is required by this native live standings view. When a focused quiz
ends and server ranks exist, offer one action that lands on the Quiz tab without
opening a sheet automatically.

### Mobile live room continuity

The live and preview room use the same dock at all widths. Compact and tall
medium windows stack stage and conversation; expanded windows (840dp+) and
short medium landscape windows (600dp+) put stage and comments beside each
other. The stage scrolls independently in a split window, including at large
text sizes. Use 8dp extra-compact and 12dp regular phone gutters and reserve the keyboard viewport for the
composer and latest comments. A cached joined-room snapshot stays mounted during
media recovery; keep the draft, disable server mutations until connected and
fresh, and offer explicit retry. The minimized player must not claim Connected
until both media and the room snapshot are ready. While automatic reconnect
or snapshot recovery is running, avoid duplicate retry requests; show one
connection cue rather than repeating the status as microphone copy. Confirmed
room removal or closure clears the session and offers a return to Rooms.
Do not reconnect because of layout or keyboard changes. Android Back dismisses
an anchored menu before navigating away from its screen; the next tap must not
be swallowed by a stale menu overlay.

### Live activity workspace

One compact tonal preview displays the activity type, turn or progress, and the
current non-spoiling prompt. Open the dedicated activity workspace only on
request; never interrupt a comment draft when a server event arrives. Games and
polls are independent, so a named 48dp switch is available if both exist.
Polls use the same preview/expanded pattern as games; their vote options have
48dp touch targets, selected labels and server-confirmed counts. The full poll
does not take over the live feed. Use one full-width accessible choice treatment in preview and live activities. Show pending feedback inside the tapped choice without changing the server-confirmed selection or vote total; allow a different choice where the service permits but do not resubmit an already confirmed choice. Closed polls present the selected vote and confirmed counts as readable, non-actionable result rows. Never apply a stale activity ID to an end, reveal or vote request. A listener may vote or open a game, whereas
launching still follows the existing host-only contract.

### Stage presence and room cues

Keep full stage seats stable so speaking never causes a grid reflow. Use
local pane width: small phones show up to three seats per row, wider phones
up to four, and enlarged text uses one or two. For 8, 10 and 12 occupied seats,
preview at most two rows and show the number remaining; a hidden active
speaker is identified beside the overflow action without reordering seats.
The complete scrollable roster opens immediately, including from More when
the keyboard or a short viewport hides the stage. The same dock exposes the
paginated listener roster whenever listeners are present; compact presence
retains occupied/capacity and listener counts. On short viewports feature an
actual active speaker, with a stable fallback and access to the stage roster. Show occupied/capacity counts, compact host/moderator
identity cues and a distinct microphone-state icon; confirmed host mute takes
precedence over audio activity. Live and offline tiles share the same local
geometry, compact name line and role/status rendering. A hidden speaker's
name appears below the See all speakers label rather than squeezing the action
horizontally. At large system text sizes move the short-turn timer below the
avatar into the seat's normal content flow; do not clip the scaled badge or
suppress the accessible deadline. Preview tiles are read-only, while live
tiles expose one named participant action. Coral timer badges reflect the existing
server-clock-adjusted Micro-Mic seat deadline; countdowns are readable on
focus without announcing every tick. The local turn uses a calm timer surface
until the final five seconds; Coral and a visible +30s action then make the
extension discoverable. At zero the deadline is advisory: do not mute, remove
the participant or disconnect audio based on a client timer. Keep the primary
mic and Back to audience controls available; extension waits for the server.
A short-turn invitation shows the known inviter, optional note and expiry,
keeps both responses disabled while in flight, and retains the invitation for
retry after a transient failure. Inline and opened invitation details use the
same absolute deadline, rounding up the last valid second; the details clock
does not depend on room events. A full stage disables accepting, not passing
or inspecting the invitation, and reconnecting explains temporarily unavailable
responses. The compact prompt retains independently labeled 48dp controls
for Details, Pass and Accept; the countdown is not a live region. The More
menu provides the same room-scoped responses when the keyboard or short
viewport hides the prompt. A stale response never accepts a replacement
invitation. Natural expiry shows a brief
non-blocking notice and leaves the listener in the audience. The solo-host idle notice
keeps the Stay live action beside the warning when space allows. A compact
pinned-comment spotlight jumps to the existing feed row and does not request
history; omit it when the viewport cannot preserve useful comment space.

### Room sheets

Audience, speaker and moderation lists use a draggable Cupertino sheet on iOS and a Material bottom sheet on Android. Speak-invitation details open only on request, leaving the inline decision and countdown visible until then. Both platforms use the same permission checks and session-scoped confirmations. Losing the room dismisses its own sheet; reconnecting does not. An expired invitation, lost seat permission, or a room that has already ended cannot be acted on from a sheet.

**Remaining Rooms component mapping.** Host edits use native labeled TextFormField and select-only DropdownMenuFormField for the supplied allowed seat values; the existing backend permits 2–12 while creation offers 8/10/12. Keep draft and error state until Save is confirmed. Host settings and live invite use the existing room-scoped Material/Cupertino sheet presentation; preview host settings uses the same scoped sheet and cannot save into a different room. Invite search retains a bounded native TextField because locked SearchBar has no max-length/input-formatter API; the existing debounced 50-character query, retry and authorization contract remain unchanged. Use native filled cards with ListTile profile identity and independent tonal Invite actions, a localized confirmed submission status and a stacked layout for large text. The sheet has one scroll surface which remains reachable above the IME. The GIF picker uses native SearchBar, single-select ChoiceChip shortcuts and filled media cards in a responsive grid; the existing media and reply contract is unchanged. Standings use native secondary tabs, TabBarView and filled ListTile cards with server ranks/points. Participant details use a scrollable filled ListTile card and an independent profile action. A speaker stage, comment bubble/gesture, real-time waveform and minimized audio player are product-specific composite layouts; retain their documented accessible behavior and native underlying controls rather than implying that these are official standalone M3 components.


The audience sheet observes fresh room snapshots while open. Do not replace
loaded pages on every audio event. A complete audience snapshot replaces the
list; a partial one merges the current preview with separately loaded pages
and removes members confirmed on stage. Search is explicitly over loaded
listeners, preserving the native text editor and scroll surface during keyboard
changes. A participant's menu follows their current role; stale permissions,
capacity or room identity must be checked again after any confirmation. Raised
hands show a capacity explanation when full; decline remains available. A
completed or no-longer-authorized queue has a readable state rather than a
blank sheet.


### Voice-room audio output

Use the room’s output button (or More while typing) without remounting the voice session. Show the OS-reported current output, not the last tapped preference. On Android 12+, list system communication devices when Android exposes them and revalidate a device before selecting it. iOS reads its current route from the shared audio session and presents LiveKit’s speaker/earpiece preferences in a Cupertino action sheet; accessories can take priority. Older Android falls back to the same preferences without guessing the active device. Offline preview options are explicitly marked as samples and do not read or change system audio.

### Offline room preview parity

The preview listener roster uses a native, lazy, keyboard-aware list with
local search and clear. Stage changes update the filtered roster without
resetting search; fixture rows are read-only and do not imply live moderation.
Keep activity access in More when the keyboard is visible, including medium
and expanded windows and enlarged text.

The independent preview must use the same local-width stage geometry, capacity heading, host identity, speaking ring, counted overflow and roster access as the live room, driven only by local fixtures. The 8-, 10- and 12-seat scenarios have a compact featured speaker when a grid cannot fit; an off-grid scripted speaker is named beside overflow. Show the activity peek independently of the stage height. When the keyboard or a small window limits the dock, combine GIFs, roster shortcuts, activity and keyboard/leave recovery in the existing anchored More menu instead of shrinking the writing area. Preview never publishes voice or accesses room services.

Preview games are local exercises, not a second implementation of server scoring. Only eligible activities appear in Start an activity: a running game or poll must end before another of the same kind starts. Starting the other kind retains existing responses and drafts. Use the shared draggable Cupertino sheet on compact iOS, a Material sheet on compact Android, and a constrained 560 dp dialog from 600 dp. A preview room dismissal closes its own modal; the activity workspace also closes when no activities remain. Keep activity input scrollable and retain the room comment draft. Seed the 10-seat moderator room with a quiz and the 12-seat listener room with a poll. Both reuse the shared activity peek and the quiz's native answer/reveal components. Local poll choices and fixture counts persist across reopening; quiz/truth choices reveal one scripted answer; word, hot-seat and story exercises keep local draft and submission state. The sheet scrolls with the keyboard and leaves the room feed and comment composer intact. Host-only launch and end are enforced in the preview controller.


### Official Material 3 component mapping (Chats)

Use the official [Flutter implementation guide](https://m3.material.io/develop/flutter), [search](https://m3.material.io/components/search/guidelines), [expressive lists](https://m3.material.io/components/lists/specs), [chips](https://m3.material.io/components/chips/guidelines), [menus](https://m3.material.io/components/menus/overview), [text fields](https://m3.material.io/components/text-fields/guidelines), and [Flutter platform adaptations](https://docs.flutter.dev/ui/adaptive-responsive/platform-adaptations).

- Inbox: native `SearchBar` (persistent local inbox search, visible Clear); single-select `ChoiceChip` with native check and selected shape; horizontal strip wraps at enlarged type. Native `Card.filled` and `ListTile` provide identity, preview, timestamp and independent menu actions. Read/unread use matching semantic container/foreground, not color alone. Existing swipe reveal is intentionally product-specific; its anchored menu, explicit actions, no automatic commit and RTL are retained.
- Recipient search: bounded native `TextField` because the backend caps queries at 50 characters; standard search/clear affordances and native `ListTile`. No new calls or fake service results.
- Conversation: native `AppBar`, shared identity slot with compact type, readable platform-scaled metadata, adaptive overflow icon; no duplicated avatar announcements. Bubble geometry, reply swipe and action preview are product composites, with native `Material`, `InkWell`, `IconButton`, `InputChip` reactions and accessible actions.
- Composer: one shared native multiline `TextField` and adaptive action slot across preview and live; standard focus border, compact 16dp field corners, keyboard-inset-aware line budget, one primary action slot, quiet GIF affordance. Correction changes semantic accent rather than adding noise. Send remains disabled when no text in edit/correction modes. Request and reply context sit immediately adjacent, not as floating overlays.
- Voice review: native progress indicator represents preview time only, not an invented waveform; capture/send remain separate. Signed-in recording still uses existing real native audio controller. Room shares and starter suggestions use native filled cards and buttons with existing theme tokens, no new palette or dependencies.

Flutter Material 3 baseline is used where newer Expressive patterns are not implemented by the locked Flutter-team package. Apple text editing and Android/iOS navigation conventions remain platform-adaptive; this is not a claim of UIKit-native rendering or physical-device verification.

#### Remaining chat interaction states

- Incoming request: shared native `Card.filled` with outlined Decline and filled Accept; actions stack on compact or enlarged-text layouts. Accept/decline remain explicit and disabled while a server decision is pending. No new request or authorization rule.
- Recovery: persistent inline error-container card with matching foreground roles, live-region status and one native text action. Keep history and draft visible; do not make a delivery failure disappear in a transient snackbar. Retry and discard retain their existing semantics.
- Edit, correction and report use a scrollable Material `AlertDialog` / Cupertino alert with the corresponding multiline input, real bounded input and disabled empty submission. The form owns its controller until route disposal. Report uses Send, not Save; correction still returns a draft.
- Read-only original-message context uses semantic heading, native tonal card and dividers for window boundaries. It stays server-authorized and never advances the read cursor.
- Voice-note recording uses the measured elapsed duration in the native determinate progress indicator; failure is announced once as actionable status, not a repeatedly announced countdown. No simulated playback state is introduced on authenticated routes.

References: [Material 3 dialogs accessibility](https://m3.material.io/components/dialogs/accessibility), [cards accessibility](https://m3.material.io/components/cards/accessibility), [snackbar behavior](https://m3.material.io/components/snackbar/overview), [progress indicators](https://m3.material.io/components/progress-indicators/overview), [Apple feedback](https://developer.apple.com/design/human-interface-guidelines/feedback/), [Apple alerts](https://developer.apple.com/design/human-interface-guidelines/alerts), and [Flutter platform adaptations](https://docs.flutter.dev/ui/adaptive-responsive/platform-adaptations).


#### Expressive attention and native interaction in Chats

- Follow [Google’s Expressive research](https://design.google/library/expressive-material-design-google-research), [M3 icon-button specifications](https://m3.material.io/components/icon-buttons/specs), [button sizing and hierarchy](https://m3.material.io/components/buttons/overview), and [Apple keyboards](https://developer.apple.com/design/human-interface-guidelines/keyboards/), [sheets](https://developer.apple.com/design/human-interface-guidelines/sheets), and [entering data](https://developer.apple.com/design/human-interface-guidelines/entering-data). Use contrast, semantic containment and purposeful shape changes to make the current action discoverable, not arbitrary decoration.
- The composer keeps one 48 dp slot: quiet Ocean tonal square microphone when idle, solid round Ocean Send when there is a draft, Iris when correcting, Coral for Stop recording. Android uses installed Material Expressive native size/shape defaults, with a static shape when Reduce Motion is set; iOS uses Cupertino press feedback and the bundled, descriptive Material icons; the locked app does not ship a separate Cupertino icon font. Input retains system text scaling, native selection (system menu where supported, localized Cupertino fallback), and the surrounding action tap region. Shared selection behavior matches room comments.
- Live and demo room shares use the same contained card. Verified live uses Coral secondary-container/on-secondary-container and a medium 56 dp Ocean Join. Unknown/ended stay neutral, only unknown can Check; pending verification cannot grant Join. Real membership/availability decisions remain with the existing service and routing. No simulated live presence in signed-in chat.
- Recipient, GIF and preview attachment sheets use the shared platform presentation: Cupertino sheet and explicit Close on iOS, Material modal bottom sheet on Android. The platform sheet helper and text-selection menu are shared with rooms, not independently reimplemented. Native Cupertino text entry in edit/correct/report alerts preserves validation and route-owned controllers.
- Recording uses a semantic Coral state with the actual elapsed clock and native determinate progress; no fabricated waveform. Playback review remains separate from explicit Send; a voice-room audio conflict still prevents recording. Native progress accessibility keeps the numeric range valid while elapsed time is separately readable. No changes to transport, codecs, auth, permission gates or demo fixtures.


#### Expressive People attention and Apple interaction

Follow [Google’s Expressive Design research](https://design.google/library/expressive-material-design-google-research), the Material Flutter guide, [button groups](https://m3.material.io/components/button-groups/overview), [chips](https://m3.material.io/components/chips/guidelines), [lists](https://m3.material.io/components/lists/guidelines) and Apple’s [segmented controls](https://developer.apple.com/design/human-interface-guidelines/segmented-controls), [searching](https://developer.apple.com/design/human-interface-guidelines/searching), and [sheets](https://developer.apple.com/design/human-interface-guidelines/sheets).

- For you / Explore retains one authoritative selection and the Explore draft. iOS uses the Cupertino sliding control with Ocean thumb, native Cupertino search entry and actual system selection/localized fallback, bundled Material search and Clear glyphs, and native press feedback for the filter trigger. When text cannot fit or motion reduction is active, use the native static selection fallback. Returning to For you dismisses the keyboard without destroying the Explore draft. No per-person API lookups.
- Language editor groups the two independent filters using role-specific selection checks (Ocean spoken, Lavender learning) inside quieter containers. Android keeps the compact Material modal; iOS uses the shared native Cupertino sheet with one explicit Close and a bottom-pinned Apply action, and an in-sheet return from searching languages. Both choices commit together only on Apply; the medium/round Material Expressive primary button has a 56dp minimum. Reset only modifies the draft. Wide windows retain the existing dialog.
- Person rows remain compact and neutral; only verifiably live presence uses Coral. The shared discovery greeting uses the native small/square tonal Material Expressive button or the corresponding Cupertino press control; existing Message uses round containment. Touch targets stay 48dp, with static shapes under Reduce Motion. No automatic messages, speculative follows, or additional actions. Public profile contact stays primary; the confirmed Coral room card retains a legible outlined Join with matching foreground/border, or a stronger medium Ocean Return for current participation. Per-person Live alerts uses the shared Cupertino sheet on iOS with one Close instead of a duplicated Material header. Preserve all relationship, search, presence and preference semantics.

### Live-room widget audit: native M3 components first

The active live room and offline room use the same component intent, not a
second independent design system. Follow the [Flutter implementation guide](https://m3.material.io/develop/flutter),
[toolbar slots](https://m3.material.io/components/toolbars/specs), [top app bar](https://m3.material.io/components/app-bars/guidelines),
[icon button states](https://m3.material.io/components/icon-buttons/specs), [buttons](https://m3.material.io/components/buttons/overview),
[lists](https://m3.material.io/components/lists/guidelines), [menus](https://m3.material.io/components/menus/overview),
[dialogs](https://m3.material.io/components/dialogs/), [loading](https://m3.material.io/components/loading-indicator/guidelines)
and [Flutter adaptive input](https://docs.flutter.dev/ui/adaptive-responsive/input).
On Apple platforms retain Cupertino navigation, control and sheet conventions,
including native text selection and dismissal; shared session rules do not change.

| Room widget family | Component contract |
| --- | --- |
| Context header, return bar, minimized player | Native small AppBar / CupertinoNavigationBar, labeled standard icon buttons for navigation, one tonal invite action; compact title and accessible attendance, separate minimize and role-specific destructive exit. Persistent player remains independently reachable above tabs. |
| Stage, speaker tile, speaking ring, role/name/state/turn badges, roster overflow | Shared adaptive stable seat layout; avatar + informational badge, not an interactive filter chip. Native InkWell with one semantic participant action; state ring and countdown are custom voice-specific content because generic Material has no speaker tile. No repeated idle animation. |
| Audience rail, member tiles, audience and invitation sheets, moderation | Fixed named avatar preview; native x-small tonal count button with padded 48dp target; scrollable native ListTile roster, SearchBar and current permitted actions. No fake availability. |
| Dock, participation, return, reactions, GIF, Send and keyboard | Material surface with focus-preserving native TextField and slots; native small round icon buttons, selected mic/hand/reaction states, square tonal return action, filled Send. The installed package lacks a stock general Expressive toolbar/connected group; use the bounded shared layout and native controls rather than create a clone. Keep the existing confirmed-state speaker spring as a feature-specific shape transition. On iOS use Cupertino dock buttons with the same accessible targets. Less frequent actions move to the named tools/More menu, not invisible gestures. |
| Conversation, comment bubbles, quotes, jump, mention, correction, reaction strip | TextField, shared message-action menu, native InkWell/TextButton with labels; semantic grouped content and typed @mentions. Message bubbles and speaking indicators are content, not fake components. Corrected text uses existing filled field, optional explanation, prior message preview and native Medium filled submit above IME; unavailable reporting uses adaptive alert. |
| Regular stage invite, Micro-Mic, audio route, leave and host settings | Centered urgent stage invite with determinate server deadline and real buttons. Micro-Mic inline filled Card and compact actions, no second invented timer. Native sheet/alert/action menu/role-confirmation controls; same server authority and draft protection. |
| Activities, poll, game editor, game cards, answers, timer, standings | Native filled cards and ListTile preview; outlined toggle answer with actual SDK selected state and visible check/radio cue. Results become readable noninteractive content. Use determinate progress for real deadlines, loading indicator for unknown waits, native forms and localized actions. Games remain host-launched and server-scored. |

Keep 48dp actionable targets, safe-area and keyboard behavior, full system text
scaling, role permissions, RTL, reduced motion and high contrast. Review native
API availability in the locked package before replacing or inventing a component.


### Voice-room layout, spacing and type composition

Apply [Material spacing](https://m3.material.io/m3/pages/spacing),
[canonical adaptive layouts](https://m3.material.io/foundations/layout/canonical-layouts)
and [applying type](https://m3.material.io/styles/typography/applying-type),
alongside Apple's [Layout](https://developer.apple.com/design/human-interface-guidelines/layout)
and [Typography](https://developer.apple.com/design/human-interface-guidelines/typography).
The following are SadaFM-specific values chosen for a compact conversation
surface, not universal constants mandated by either design system.

| Layout or role | Shared rule |
| --- | --- |
| Extra-compact phone (<360dp) | 8dp outer gutter, single pane, compact stage summary if needed. |
| Regular phone (360–599dp) | 16dp outer gutter, shared by stage, conversation and dock. |
| Medium/expanded (>=600dp) | 24dp outer gutter; content centered and bounded. |
| Split presentation | 24dp pane gap; by default >=840dp or short landscape >=600dp. At enlarged system type, allow one readable pane below 1200dp. Single content cap 840dp, two-pane cap 1280dp, composer cap 840dp. Preserve session, editor and feed when the breakpoints or system type change. |
| Stage/reading boundary | 4dp spacing between stacked sections; stage budget still preserves comments. |
| Room bar | Native 56dp Android and 44pt iOS at ordinary sizes. Title 16/24 Android, 17/22 iOS; secondary metadata 12/16 or 13/18; keyboard cue 14/20 or 15/20. Compute height from the actual localized style and system scaler; move the iOS title onto its own row if the stack will not fit 44pt. |
| Comments | Body-medium 14/20 Android, 15/20 iOS. Use an emphasized body-small role for quoted text rather than a cramped button label. 8dp bubble horizontal inset, 4dp vertical inset, 48dp avatar slot with 32dp image and 4dp separation. Keep related comments visually grouped, author names and mentions semantically identifiable. |
| Audience and stage | Retain compact 12sp participant names, use the actual label leading for the audience rail instead of setting line-height to 1.0, calculate its height from the current TextScaler. Name/role/connection semantics remain accessible through the roster. |
| Editor | Same room gutters, actual body-medium input, multiline draft grows only as needed. Place role actions outside the writing area where possible; preserve 48dp minimum targets, safe area and keyboard-aware scrollable comments. |

Do not force all text to fit by reducing font size or capping system scaling.
Keep the platform typeface and script geometry, reflow content where necessary,
and avoid repeating room navigation or labels in the conversation area.

### Voice-room follow-through: recovery, minimized session and activity actions

Use [Material 3 loading guidance](https://m3.material.io/components/loading-indicator/guidelines), [Google Expressive research](https://design.google/library/expressive-material-design-google-research), and Apple's [feedback](https://developer.apple.com/design/human-interface-guidelines/feedback), [sheets](https://developer.apple.com/design/human-interface-guidelines/sheets) and [progress indicators](https://developer.apple.com/design/human-interface-guidelines/progress-indicators) to keep attention on the next meaningful action.

- Minimized player: a 48dp target with actual Android selected state or iOS Cupertino press feedback for the microphone and raised hand. Return remains independent from the destructive leave control. Leave has a separate error-tonal mark and still requires confirmation; reconnect and host-muted states retain their existing safe permissions.
- Recoverable warnings use tonal filled cards; the idle host warning is amber with one Ocean Stay live action. Stack the action when available width or text scale is constrained. Bluetooth recovery keeps its action label while blocked or pending, uses an indeterminate indicator only during actual work and provides a static equivalent under Reduced Motion.
- Activity start, send, reveal and advance are decisive actions: use native Material small/medium filled buttons with 48/56dp targets, and platform Cupertino filled buttons on iOS. Hints, alternate activities, ending and stopping remain quieter. Answers retain selection marks, counts and server-confirmed state; on iOS use native Cupertino press targets with accessible selection.
- Live activity editing and ready-pack pickers use the platform sheet and shared scroll controller. Choice-only demo poll/quiz pairs may use a shorter native iOS sheet (35% top gap on tall, standard-text phones) to keep speakers visible; text editing, short screens and enlarged text retain the full sheet. Keep both game and poll responses, keyboard drafts, role gating, and room-scoped dismissal independent of the presentation.

### Engagement games: voice-first play, meaningful results

Follow [Material selection/chips](https://m3.material.io/components/chips/guidelines), [cards accessibility](https://m3.material.io/components/cards/accessibility), [Apple designing for games](https://developer.apple.com/design/human-interface-guidelines/designing-for-games), [game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls) and [feedback](https://developer.apple.com/design/human-interface-guidelines/feedback). A game should help people speak and learn together, not replace the room with a generic dashboard.

| Mode | Attention and action |
| --- | --- |
| Hot Seat | Coral identity; one question, actual speaker or Your turn, then Next turn if eligible. Voice remains the primary live interaction. |
| Quick Quiz | Iris prompt; full-width answer choices, selected mark, and server-confirmed correct/wrong results plus explanation when provided. Round position is labeled from the server; no invented percentage or timer. |
| Word Clue | Ocean prompt and masked word while guessing, explicit Send with keyboard action, then revealed answer and vocabulary save. Multi-clue position is based on confirmed sequence values. |
| Two Truths | Rose prompt; choose the false statement, then show confirmed answer. The statement author cannot guess against their own round. |
| Story Chain | Periwinkle prompt, readable author/contribution lines, current speaker cue, and explicit Send for the eligible speaker. A failed or disconnected submission retains the draft. |
| Poll | Amber prompt, neutral choice rows, Ocean selected state. Real vote counts are displayed, with a quiet proportion bar only when both counts and a positive total are known. Do not display percentages or infer missing counts. |

The same semantic heading, colored prompt card and answer roles are reused in live and preview. Native Material and Cupertino targets remain at least 48dp; color never replaces a selected/check or revealed-result label. Keep flag clues independently accessible without exposing answers. Setup uses the same six modes in the same order, with concise localized descriptions and searchable ready packs (EN/FR/AR); editable forms remain separate from confirmed answers. Keep launch permissions, activity/poll coexistence, live voice continuity, and keyboard draft ownership unchanged.

### Activity-aware room: less work, more conversation

The same activity rail handles the live and preview room, with a clearly named, semantic alternate action where it fits and a labeled native icon on very small or enlarged-text screens. When the active pair changes, choose a useful initial activity (the player's turn or unresolved vote), and retain manual selection across realtime state updates. Never auto-open an activity, shift comment focus, or reconnect voice as an engagement changes.

A poll offers two full-width native vote targets directly below its compact prompt only when both options fit and the measured body can still retain the complete visible stage grid plus a readable comments reserve. Otherwise use the familiar expandable card. The keyboard always suppresses inline votes; the same existing backend vote or local preview controller handles every entry point. Counts, selection, pending state and progress remain authoritative. No duplicate Answer submitted text in the inline rail; the selected check and count provide the feedback. Alternate switches use each game's semantic accent and native press affordance; a game and poll remain independent.

Host quick setup selects a valid mode from the room category; known categories prioritize relevant local packs in the practice language. An authored question can prefill Hot Seat. Only untouched, still-eligible forms receive the suggestion, with manual editing and browsing available. No automatic launch. Remember confirmed pack and quiz count/difficulty choices in the active account's app session when personalization is enabled, with room topic taking precedence for pack relevance. No request for extra profile data or new storage API. A different account never inherits a previous account's choices.

### Web-parity Activity Studio and smart pacing

Adapt the web engagement peek, Activity Studio and Autopilot to the room's
native mobile layout instead of copying the desktop dashboard. Refer to the
[web activity peek](https://github.com/Melkabli05/SadaFM-frontend/blob/6cfc7cc5fc350be130d2f01604a26fc591667f5f/src/app/features/room/ui/room-engagement-peek/room-engagement-peek.html),
[Activity Studio](https://github.com/Melkabli05/SadaFM-frontend/blob/6cfc7cc5fc350be130d2f01604a26fc591667f5f/src/app/features/room/ui/room-engagement-dialog/room-engagement-dialog.html)
and [Google's expressive research](https://design.google/library/expressive-material-design-google-research).
The recommendation uses the real room's topic, authored question and attendance;
the host chooses Quick start explicitly or customizes the ready pack, question,
difficulty, timing and options. The demo launcher has the same recommended-first
hierarchy. All six games remain available as permitted; no launch replaces an
active game or poll without permission.

Use native Material/Cupertino choice targets for each available short Poll,
Quick Quiz or Two Truths option; reserve space for every visible choice before
offering inline interaction. No inline flag clues, revealed answers, or choices
authored by the requesting player in Two Truths. Collapse to a compact peek
while typing, when stage/reading space is constrained or with enlarged text.
Retain separate game and poll responses, comment draft and voice connection.
Hidden poll results must omit both counts and proportion bars even if a
snapshot supplies masked counts; only the server can release results.

The service's epoch-millisecond deadlines and synchronized clock drive local
display, not results. Poll expiry and quiz reveal/review/advance run on the
backend. Hosts may opt into in-app timed Hot Seat advancement or Word Clue
reveal; the timer is scoped to the room and current activity, checks fresh
connection, host role, foreground, activity ID, deadline and expected turn,
and stops on stale state, failure, manual pause or room release. Never infer
all voters from hidden totals or auto-reveal based on a local answer.
The optional chooser sends a real selected current stage member and expected
turn; the server validates both. Story starter text only edits the eligible
speaker's draft in the practice language. Actual story progress and word-guess
feedback are read from the snapshot; vocabulary save remains reveal-only.

### Activity results, Word Clue board and story completion

Use expressive containment for meaningful feedback, not permanent celebration.
Quiz and Two Truths results distinguish the player's confirmed outcome from
room-wide results and only display points and totals present in the revealed
snapshot. A Two Truths creator sees bluff feedback, not a guessed-answer verdict.
The Word Clue board uses the actual server mask, preserves connected Arabic
script, and does not reconstruct hidden answers. Hot Seat's optional conversation
ideas reveal existing follow-up prompts and vocabulary hints on demand.

The completed story remains available in the room. Only the host can finish a
story with at least one contribution. Contributors choose their own named,
anonymous or private setting; missing or unknown permission is excluded by
default. Copy uses the freshest completed story, removes anonymous author labels
and excludes every unapproved line or starter. Preview exercises the same consent
controls on local sample state and never presents fixture activity as server
content. Clear activity requires a separate confirmation, not the Finish action.

A named poll is an explicit host setup choice. Anonymous is the default. The
named-vote notice is always visible before voting; named polls therefore expand
rather than offer inline voting. Show voter names only from the server's visible
voter IDs and already-known participant records, never when results are hidden.
All controls use native Material/Cupertino targets; full nonlinear text scaling
and RTL still apply. Cache the theme per actual platform, brightness and contrast
so that a previous Android preview cannot accidentally mask the iOS conventions.

### Play without leaving the conversation

Follow the web [contextual room discussion composer](https://github.com/Melkabli05/SadaFM-frontend/blob/6cfc7cc5fc350be130d2f01604a26fc591667f5f/src/app/features/room/ui/room-discussion/room-discussion.ts):
the activity rail is the first interaction, not a link to another screen.
Eligible Word Clue and Story Chain participants tap the prompt to use the existing
room dock, with a distinct action, context label and explicit return to chat.
An eligible new story turn may offer this context once, only when no comment or
reply is being written, and never automatically opens the keyboard.
Chat and activity drafts are independent. Send validates the confirmed activity ID
and turn; a rejected submission keeps the draft. The mic remains accessible.
Short choices and outcomes stay on the rail. Explicit expansion reveals more
details within the room, preserving the stage and comment feed where space allows;
the preview uses the same pattern rather than a game sheet. No room reconnection
or activity launch is caused by opening the composer or expanding details.

### Expressive activity identity and confirmed feedback

Apply [Material 3 Expressive research](https://design.google/library/expressive-material-design-google-research)
and [button groups](https://m3.material.io/components/button-groups/overview)
to the inline room interaction, not a new game screen. Use the native
`MaterialShapes` library for the compact glyph: distinct shapes for each
game, with existing SadaFM on-container/container color pairs reversed for
a high-contrast identity. Glyphs are noninteractive and decorative; the
nearby text names the game. A directional expressive surface contains the
prompt, and a contained expand affordance distinguishes details from play.
No repeating "using room composer" label while the contextual dock already
identifies the current game.

Choice targets use connected outer/inner corners, native button state layers,
and confirmed selection changes shape as well as color and icon. Selection
keeps the system primary roles, not the decorative activity color. Numbered
quiz choices help participants refer to options in a conversation. The native
Cupertino button keeps its own press feedback, matching the grouping and
selected shape. At enlarged system text, prefer the rounded-square shape
rather than squeezing content into a pill.

Make confirmed result feedback distinctive through an accessible success or
error container and a single short glyph transition; no repeat animation
on unrelated snapshots, no motion when Reduced Motion is enabled. Timer
digits remain stable and tabular; only the final ten seconds change to the
error-container role. All countdown progress and vote counts remain based
on confirmed server data; no decorative animation implies a game event.

### Game-mode stage and Word Clue

While any game or poll is visible, the conversation-first room replaces the
large speaker grid with a fixed, single-row roster: eight stable seats on
a regular or small phone, without horizontal scrolling. The remaining
speaker count for 10/12-seat rooms is a visible overflow marker; if an
overflowed participant is speaking, the marker signals it without moving
seats. Wider panes may show all twelve. The entire compact row is one
48dp-plus roster target (no tiny per-avatar buttons), with the actual
participant names, roles, microphone, turn and countdown states exposed in
its accessible label. A separate audience-count control opens the audience
roster. Keep the existing summary on short keyboard/large-text layouts
and restore the regular grid when the activity ends. Never recreate the
voice connection or clear the comment draft.

Match the web [Word Clue board](https://github.com/Melkabli05/SadaFM-frontend/blob/6cfc7cc5fc350be130d2f01604a26fc591667f5f/src/app/features/room/utils/word-clue-game.utils.ts)
using individual tonal letter tiles from the **server's visible mask only**.
Preserve exact mask separators and connected scripts; long/large-text
patterns fall back to readable text. Show the clue and mask in the room
and in the same contextual composer while guessing. An unsuccessful
confirmed guess provides a quiet retry cue without revealing the word or
discarding the separate conversation draft. A solved state uses the real
rank and points if supplied. Host/moderator hint and next-clue controls
appear on the rail when they fit, with reveal only for the host/moderator
or author. Sending these actions revalidates the current activity and
confirmed capability; the server remains authoritative. Notebook saving
still only uses the revealed answer. No guesses or hidden answers are
reconstructed from other participants' messages.

The local Word Clue preview has three English practice words with translated
clues, repeated guesses, controlled hints, explicit reveal/next, and
independent activity draft. Correct preview guesses reveal the local sample
answer; live correct guesses do not reveal it to other players. The next
round resets only the game draft and its local result. No fake score or
unrequested backend endpoint is introduced.

### One contained game surface, less reading and fewer taps

For every activity, use the familiar Material 3 first-level in-room card as
the shared interaction surface. Follow the [Expressive research](https://design.google/library/expressive-material-design-google-research)
and [connected button group guidance](https://m3.material.io/components/button-groups/overview).
The small Material glyph identifies the game; the full-width emphasized
prompt is the primary content. Progress/turn/deadline use compact secondary
text, not another heading. The game card contains its actual inline controls,
with distinct semantic nodes inside the native Card; do not fragment one
activity into several detached surfaces. The alternate game/poll switch is
compact on phones and labeled in a wide pane.

Show valid short choices inline even on a 320dp phone whenever the measured
options and reserved comment height fit. Retain the complete details route
when the keyboard, very large text, named-vote disclosure or long content
needs it. Closed poll aggregates are readable inline only if the server has
released them; identities remain in the explicit details view. Answer feedback
uses confirmed selection and explanation only. No duplicate "answer
submitted" text when the selected choice already communicates it.

Word Clue embeds its letter board inside the activity surface, with one
explicit guess icon at a 48dp target, connected host hint/reveal controls
and quiet result feedback. Short localized visual action labels retain
descriptive accessible labels. The contextual composer keeps the game title
while the room's prompt is visible; restores the prompt when the keyboard
opens or the window is short. Preserve the single-row eight-speaker stage,
participants, comment drafts, microphone reachability, reduced motion and
all role/round/permission checks. Live Hot Seat and submitted Story turns can
advance in one tap only for the allowed host/moderator/current speaker;
Two Truths reveal only for the existing authorized role. No automatic game
submission or advancement is introduced.

### Room activities: timing and standings, without extra chrome

Web parity means a compact game header has the game identity, essential prompt,
and a countdown for a known active deadline. The countdown combines tabular time
and determinate Material progress, shifts to the error container at the final
ten seconds, and moves with the contextual composer on short or keyboard-open
rooms. Opening a game, moving focus, or reopening a room must not reset its
deadline. Live timing comes from the service clock and confirmed timestamps;
the preview uses explicit sample deadlines and never changes live state.

Do not place an expand arrow beside every activity. The title/prompt itself can
open the detailed workspace; when the header is a direct response action, its
existing distinctive game glyph opens details with a labeled 48dp target.
Preserve both direct play and necessary host controls.

Scored games expose standings only when scores exist. Reuse the server's
room-scoped overall, quiz, word, truths and story ranking fields, without
recalculating live scores. The game entry opens the relevant tab. A compact top
three podium uses participant portraits and the mode's tonal roles; tied ranks
remain truthful. The current person's score stays visible, including when they
are outside the podium. The remainder uses readable native list rows and
reflows into a list at enlarged text sizes. The leaderboard is a room-scoped
native sheet/dialog, never an automatic interruption, and does not reconnect
voice or discard comments. Poll results are not a competition; keep them
separate. Offline standings are explicitly labeled preview data.
