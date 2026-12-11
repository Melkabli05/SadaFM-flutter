# v0.6 — Intelligent Expressive Experience

This is a local-demo source redesign of v0.5, not a production integration. Native SDK Material 3 components are used with Expressive-inspired themes; no claim of official Expressive parity or migration to material_ui. No dependency added. Platform fonts remain in use. The prior route inventory and API implementations are retained unchanged.

## Design decisions

Forest & Sand replaces the blue web theme. Light background #F9F8F3, primary #38664F, primary container #D2EAD7, secondary container #F2DDB0, tertiary container #E5DFF5. Dark background #141813, primary #A3D2B0, primary container #254C37. Use the paired foreground roles from ColorScheme, not arbitrary colors. Native theme owns shapes, typography, inputs, buttons and navigation. Activities and achievements have tonal accents; chat and settings stay neutral. No new custom generic widget library. Minimum interaction sizes targeted at 48 logical pixels; actual target coverage and large text need device testing.

## Implemented source changes

| Feature | Behavior | Limit |
|---|---|---|
| Discovery | Active room first, then profile learning-language rooms, stable original order within groups; explicit filters override ordering. Tappable tonal cards with no nested join button. Keyboard-aware creation sheet defaults to first supported learning language, falls back to Arabic demo native language; uses profile display name. | Local fixtures, not a personalized server feed. |
| Voice rooms | Adaptive stage sizing and columns; local mute indicators; role-aware hand action; draft retained in session and cleared only on successful local send; primary control shape and color changes. | Demo roles inferred from existing fixtures, no audio or server permission verification. |
| Engagements | Native scrollable sheet, tonal activity identities, visible room language, host-context launcher and end-preview controls. | Selection previews only, not real activity initialization or scoring. |
| Navigation | Persistent branch state; single shared mini-room widget accessible on root destinations and conversation routes; return, mute/hand, leave with confirmation and stale-room check. | Local room session only. |
| Chats | Per-conversation in-memory drafts, inbox draft preview, pending request count, mute indicators, RTL bubble geometry and reduced-motion-aware scrolling. | No private messaging API or secure storage. |
| People | Scrollable quick profile sheet and more comfortable row spacing. | Local fixtures; real matchmaking/presence pending. |
| Connections | Filled Follow vs tonal Following, block guard, tab scroll restoration. | Local relationship state only. |
| Profile | Native/learning language tonal distinction; repeated checkbox selection does not reset proficiency. | No actual avatar upload or profile server wiring. |
| Achievements | Distinctive tonal badge previews with explicit demo label. | No awarded progress claimed. |
| Notifications | Visible unread summary; existing read/remove/undo and filters retained. | No SSE/FCM. |
| Settings | Simplified hierarchy, existing native theme and language controls. | In-memory preferences only. |

## Next vertical slices

1. Run bootstrap and verify scripts; fix build, analyzer and widget issues before claiming runtime success.
2. Obtain pinned DTO/event schemas, activity catalog, service origins and Auth0 native configuration. Connect authentication and profile, then discovery SSE.
3. Connect LiveKit and participant snapshot recovery, with real device audio/background/permissions. Integrate comments, stage, activities and poll operations without publishing client data packets or recreating server rules.
4. Wire social, notification SSE and FCM, preferences, avatars, achievements. Implement private chat only when approved backend contract exists.
5. Test 320/390/600+ logical pixel widths, large text, RTL, dark mode, keyboard, reduced motion, accessibility and two-device recovery. Verify all authorized roles. Capture actual running screenshots, not mockups, before visual sign-off.
