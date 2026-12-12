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

Forest & Sand is the mobile identity: forest green with warm sand, soft sage, lavender and warm neutral surfaces. Keep the existing SadaFM mark. System appearance is the default; account preferences can select system, light or dark mode. `MaterialApp` also supplies high-contrast light and dark themes.

`ColorScheme.fromSeed` uses the official expressive dynamic-scheme generator. SadaFM then pins its brand colors and key foreground/background pairs. Remaining fixed, surface, tint and variant roles come from that complete generated `ColorScheme`; do not construct partial schemes or add raw feature palettes.

| Role | Light | Dark |
|---|---|---|
| Primary / on primary | `#38664F` / `#FFFFFF` | `#A3D2B0` / `#153B27` |
| Primary container / on container | `#D2EAD7` / `#173D2C` | `#254C37` / `#D2EAD7` |
| Secondary / on secondary | `#74541C` / `#FFFFFF` | `#E4C78E` / `#3D2C0C` |
| Secondary container / on container | `#F2DDB0` / `#513B16` | `#594622` / `#FFE8B8` |
| Tertiary / on tertiary | `#594782` / `#FFFFFF` | `#C9BDF1` / `#30204F` |
| Tertiary container / on container | `#E5DFF5` / `#403267` | `#493568` / `#EEE8FF` |
| Error / on error | `#BA1A1A` / `#FFFFFF` | `#FFB4AB` / `#690005` |
| Error container / on container | `#FFDAD6` / `#410002` | `#93000A` / `#FFDAD6` |
| Surface | `#FFFFFF` | `#191E18` |
| App background / surface lowest | `#F9F8F3` | `#141813` |
| Surface container low / container | `#F5F4ED` / `#EFEEE6` | `#1D231C` / `#252C24` |
| Surface container high / highest | `#E7E8DF` / `#DFE3D9` | `#30382E` / `#394136` |
| On surface / on surface variant | `#1D211C` / `#454B43` | `#F0F3EB` / `#C4CDC0` |
| Outline / outline variant | `#747B70` / `#C5CBBF` | `#90988D` / `#454D43` |
| Inverse surface / on inverse surface | `#2E322D` / `#F0F1EA` | `#E2E4DA` / `#30352E` |
| Inverse primary | `#B8D7C1` | `#38664F` |
| Scrim / shadow | `#000000` / `#000000` | `#000000` / `#000000` |

High-contrast themes use contrast level 1 and stronger primary pairs while preserving readable secondary, tertiary, error and surface pairs. Use a label or icon with color whenever color describes microphone, connection, permission or selection state.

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

## Motion

The official Expressive button variants supply their Material interaction feedback. `SadaMotion` provides 150 ms fast, 240 ms standard and 380 ms emphasized durations for local state animations. Check `MediaQuery.disableAnimationsOf(context)` through `SadaMotion.duration` before adding animation. Navigation, sheets and dialogs use their native Material transitions. Do not animate audio, progress or game outcomes from guesses; render authoritative server state.

Live-room listeners and speakers can explicitly switch between speaker and phone earpiece using LiveKit's audio manager. Never force the speaker over a wired or Bluetooth route, auto-change output after a route event, or connect output choice to microphone consent. On Android, request the nearby-device permission only after the user chooses to join a room. If they decline, continue audio through the phone and offer a retry or settings path. A route change must not unmute the participant.

## Flutter compatibility

The project uses Flutter 3.50.3 and Flutter team's `material_ui` 1.13.0, already present in `pubspec.yaml` and the lockfile. The package is the official Flutter Material library.

| Capability | Current implementation |
|---|---|
| Expressive `FilledButton` and tonal variants | Enabled in the app theme |
| Expressive `OutlinedButton`, `ElevatedButton` and `IconButton` variants | Enabled in the app theme |
| Expressive selectable icon-button states | Use native `isSelected`/`selectedIcon` where that interaction is genuinely a toggle |
| Material shape catalog and morphable `MaterialShapeBorder` | Used for the voice mark and achievements; otherwise prefer standard shapes |
| Material expressive spring tokens | Available in `material_ui`; component variants use their built-in behavior |
| Search, segmented selection, navigation, sheets, dialogs, chips, progress and forms | Use native `material_ui` widgets and standard component theming |
| Expressive button groups, split buttons and expressive toolbars | No matching stable component is used in this app; use simple native actions and standard selection/menu patterns |

The current Flutter package has partial Expressive support; setting `useMaterial3: true` alone is not full M3 Expressive. Do not add a separate Expressive library to imitate missing components. Reassess the compatibility table when the locked Flutter package changes.

## Feature direction

| Feature | Treatment |
|---|---|
| Authentication and onboarding | Focused, welcoming identity; short native forms; explain private profile fields |
| Room discovery | People, room title, language and server participant count first; search loaded rooms; active room state remains available |
| Voice rooms | Expressive room summary; fixed, permission-aware stage action and reaction controls; show speakers and real audience; use native sheets for details and host actions |
| Engagements | Tertiary-tonal active activity, clear server-owned prompt/result state and a compact native launcher |
| People and profiles | Calm rows with server-provided language and match reasons; shared identity header; no local match score |
| Achievements | Distinctive badge shape and server-provided title/description/progress only |
| Private messages | Calm preview treatment; remain out of production navigation until a private-message contract exists |
| Notifications | Quiet lists and server unread state; no promotional cards |
| Settings | Restrained forms and native switches; theme/language selections reflect saved preferences |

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

Use `go_router`, `NavigationBar` for compact windows and `NavigationRail` at 700 dp and wider. Keep screens scrollable, content width constrained and native sheets keyboard-aware. Respect safe areas, orientation changes, text scaling and the platform reduced-motion preference.

## Android and iOS adaptations

Keep one Forest & Sand identity, one feature tree and one source of truth for room, people and account state. Use Material 3 navigation on Android. On iOS, use the Flutter team's `CupertinoTabBar` for compact global navigation, with the same destinations and shared `StatefulShellRoute.indexedStack` branches. At 700 dp and wider, use the existing navigation rail so five primary destinations remain reachable beside the content. Discovery changes from one column to two columns at 600 dp of available content width; the room model, tile action and provider remain shared.

Use `showAdaptiveDialog` with `AlertDialog.adaptive` for confirmations. Render destructive actions with the platform's destructive treatment and require confirmation only for irreversible or privacy-sensitive operations. Keep platform transitions and interactive back gestures on Flutter/go_router defaults; don't add a custom horizontal gesture that competes with iOS back. The in-app Cupertino widgets are Flutter-rendered controls and must not be described as UIKit views or as guaranteed Liquid Glass. Do not paint glass effects onto the SadaFM content layer.

Flutter's bundled `material_ui` implementation uses the Flutter team's `cupertino_ui` package for adaptive Material controls. Keep the matching Cupertino localization delegate in `AppLocalizations.localizationsDelegates`; adding a Flutter SDK Cupertino widget without its matching delegate can crash when it builds. The two packages are pinned by the lockfile and documented as a compatible pair.

For adaptive content, make layout decisions from current available width, not device names or orientation. Use 600 dp as the compact-to-medium reference for room discovery, keep the 700 dp rail threshold as an app-specific fit decision, and retain the 840 dp content cap. Keep background content edge-to-edge only where platform system insets protect touch targets and text. Confirm status and navigation bar contrast under gesture and three-button navigation on a built Android target before release.

`docs/PLATFORM_READINESS.md` records the code audit, actual device/tool availability, policy dependencies and verification still outstanding. Its audit is not a store-compliance declaration. In particular, in-app account deletion does not supply Google Play's required external request resource; the client currently has no user-report flow or report API; and server-sent in-app alerts are not APNs/FCM delivery. Keep these blocked on the real backend and store-owner inputs instead of adding simulated controls.

Use `EdgeInsetsDirectional`, directional alignment and localized `MaterialApp` labels. Support English, French and Arabic, including RTL layout and mixed-direction message content. Do not reverse the text direction of a message just because the surrounding interface is RTL. Do not use flags as language identifiers.

Keep native widget semantics. Give icon-only actions a localized tooltip, retain readable status labels, avoid color-only state and keep touch targets at least 48 dp. Test high contrast, screen-reader focus, 320 dp width, 1.5× text, keyboard and reduced motion. Do not claim accessibility certification from source inspection alone.

## Architecture and ownership

Keep the feature-first layout, Riverpod state and `go_router`. Screens watch providers and coordinate navigation; reusable feature widgets receive typed data and callbacks. `MemberIdentityHeader` is shared by the owner and public profile. Cross-feature primitives stay in `lib/design_system`; domain views stay in their feature. Do not add a generic widget framework or another state layer.

The server remains authoritative for authorization, matching, room membership, activity state, scores, achievements, notification state and persistent preferences. Keep demo fixtures and private-chat previews separate from the native production routes. UI changes must not change service contracts or promote a demo state to production.

## Acceptance and evidence

For UI changes, read this file, inspect the existing feature and tests, then implement the smallest complete interaction. Run formatting, analysis, unit/widget tests and the narrowest relevant integration test. Check a narrow Arabic layout, large text, dark/high contrast, reduced motion and a real rendered screen where available. Record exact commands and unavailable checks in `harness/build-log.md`.

## References

- [Material 3](https://m3.material.io/)
- [Google research behind Material 3 Expressive](https://design.google/library/expressive-material-design-google-research)
- [Flutter Material component catalog](https://docs.flutter.dev/ui/widgets/material)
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
