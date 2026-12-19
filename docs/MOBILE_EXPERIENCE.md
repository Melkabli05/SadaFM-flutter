# Mobile experience baseline

This Flutter repository contains the native Android and iOS app. The earlier v0.6 preview-only design description is superseded. The default route uses the account, discovery, voice, social, notification, profile, achievement and preference services described in `docs/IMPLEMENTATION_STATUS.md`; local fixture screens remain isolated in the preview entry.

`DESIGN.md` is the authoritative visual system. It records the Ocean & Coral roles, typography, spacing, shapes, motion, component compatibility, feature direction, accessibility and acceptance checks. `docs/ARCHITECTURE.md` remains authoritative for Riverpod, go_router, feature ownership and component boundaries.

## Current implementation boundaries

- Material 3 is the baseline. The project already depends on Flutter team's `material_ui` 1.13.0; the app enables its Expressive button variants and uses its shape catalog. No design dependency was added for this pass.
- Room discovery requests one server first page of up to 100 rooms for the chosen language; language-scoped discovery SSE supplies live room and participant-count updates. There is no local room search or load-more action on this Angular-aligned page.
- Voice controls and room activity state are server-authoritative. The app-scoped LiveKit session survives route changes; the native app joins muted and allows an explicit local mute while recovering.
- Match reasons, languages, unread counts, achievements and preferences are displayed from their owning services. The client does not calculate matching or achievement progress.
- Private messaging is client-wired on the redesign branch, including native Chats and voice notes. The separate demo preview stays isolated. Native push registration and tap routing are client-wired; configured-device delivery and staging verification remain open.

## Expressive treatments now in the native UI

- The web-aligned Ocean blue/Sky, Coral/Rose and Lavender/Periwinkle light, dark and high-contrast themes define the complete Material `ColorScheme`, semantic component styles and accessible button sizing.
- People uses the native `SearchBar`, preserves query text and provides a localized clear action. Directory search retains the service's 50-character limit and debounce. Rooms uses quick language chips and a native language picker.
- Room summaries and the active-room return control use the SadaFM voice identity surface. The persistent in-room banner shows the current room, confirmed host profile, explicit audio/participation state, safe microphone controls and confirmed leave (including host handoff). It stays directly above compact tab navigation, at the bottom of the content column beside a wide navigation rail and on detail routes. The compact treatment in Chats and above the keyboard keeps the title, status and essential controls while removing secondary visuals. The active room itself uses its own toolbar instead of a duplicate banner. Joined-room stage actions and reactions stay in a safe-area-aware bottom toolbar while room content scrolls.
- Stage actions prioritize the current user's available task, including microphone, invitation, stage and raised-hand states. Microphone labels and icons change together, and local transition timing respects reduced motion.
- Activity selection uses compact, wrapping native choices with type-specific icons. Quiz and other multiple-choice answers use vertical, full-width controls. Activity containers use their individual semantic tones; confirmed correct and chosen incorrect answers use green/check and error/cross cues respectively.
- Owner and public profiles share the same calm, neutral identity header. Spoken-language details use aqua containers; learning-language details use lavender. Achievements use the Material gem shape and only display server-provided descriptions and progress.
- Chats, alerts and settings retain calm list/form layouts through shared component themes; alert event marks use role-specific accents while unread surfaces remain neutral. The live Chats tab and the separate demo preview share inbox row and filter layout primitives but never share data. Filters wrap with enlarged text. Recipient search and its results scroll together above the keyboard; profile contact actions precede secondary details. The signed-in in-room keyboard layout retains participation, More and Leave; the preview retains its participation and Leave controls. On short windows the shared dock replaces a measured oversized labeled grid with a single icon row and active label beside Create; all destinations remain accessible.

## Verification limits

Widget tests cover expressive theme variants and semantic color contrast, a 320 dp Arabic RTL high-contrast room-discovery layout at 200% text, Android/iOS tap-target sizes, tap labels and text contrast. Adaptive tests cover the 600 dp discovery grid, 700 dp rail, 840 dp content cap, split-display hinge selection and a landscape speaker stage. Motion tests cover Android remove-animations and iOS Reduce Motion. The active-room composer is checked above a simulated keyboard inset; source and device evidence, including screenshots, is recorded in `harness/build-log.md` after execution.

Local tests and controlled integration responses are not staging or production evidence. `scripts/check_release.py` remains the release gate. Private messaging staging and device checks, remote push delivery, deployed-service authorization, comparative usability results and complete iOS physical-device verification remain outside the evidence recorded for this visual pass.
