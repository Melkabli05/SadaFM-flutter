# Feature-first architecture · v0.6

This document describes the Flutter application as it is implemented. Keep its existing feature-first layout, Riverpod state management, `go_router` navigation, Material widgets and shared design system. Do not add a competing state framework, generic component library, speculative repository layer or generated wrappers.

## Feature ownership

The app has `achievements`, `auth`, `chats`, `connections`, `discovery`, `engagements`, `notifications`, `people`, `profile`, `rooms` and `settings` features. A feature owns its API adapters, models, providers, screens and product-specific widgets. Use only the folders a feature needs.

| Area | Owns |
|---|---|
| `core/network` | Shared HTTP client, cursor queries and server event transport |
| `design_system` | Material theme, semantic theme access, cross-feature primitives and request feedback |
| `features/<name>/data` | Feature-owned HTTP adapters and fixtures that are explicitly demo-only |
| `features/<name>/models` | Feature-owned response and domain models |
| `features/<name>/presentation/providers` | Riverpod data access, shared feature state, mutations and reconciliation |
| `features/<name>/presentation/screens` | Route composition, screen-level state and navigation |
| `features/<name>/presentation/widgets` | Feature UI, including reusable views and local interaction flows |
| `l10n` | Translations and language labels |

Data and model code must not import presentation code. A feature must not import another feature's route screen. Cross-feature behavior should call the owning feature's provider or a shared design-system primitive.

## Smart containers and view components

Keep the distinction useful rather than absolute:

- A route screen or local flow may be a smart container. It watches feature providers, coordinates navigation and owns temporary state such as search text, debounce timers, form drafts and pending button states.
- A reusable view should receive typed values and callbacks. It should not construct API adapters, own shared business state or reach into an unrelated provider. Split the view from its local state owner when that improves clarity or reuse.
- Put server calls, authorization-sensitive reconciliation and cross-screen state in the feature provider. Keep server-owned permissions and persistent business rules on the server.
- Extract a product component when the same concept repeats or a UI section has a clear job. Keep domain components in their feature; do not make a generic wrapper for a single Material control.

Examples in the current code include `AccountPreferencesForm`, `ProfileEditorForm` and `ProfileDetailsEditor` as callback-driven views, `ProfileDetailsSummary` as a reusable profile section, `StageActions` as a room action view, and `RoomParticipantTile` as a room-specific shared row. `AccountSettingsScreen`, `ProfileEditorSheet` and `LiveRoomScreen` coordinate providers and user flows. Native platform details with an app-level purpose, such as IANA time zone lookup, live in `core/platform` and expose only the value the feature needs.

## Shared UI and state

Use `design_system/theme.dart` for semantic color, type, shape and spacing. `design_system/widgets.dart` contains cross-feature primitives such as `PersonAvatar`, `PageBody`, `EmptyContent`, context accessors and consent helpers. Keep participant rows, profile forms and other product-specific pieces under their owning feature.

Riverpod providers are the source of shared client state. The live voice session is owned by `rooms` and remains independent of route navigation. Connections, preferences, profile, discovery, notification and activity operations remain under their feature providers. Do not duplicate server-authoritative state in a widget or infer success from a request alone when an existing reconciliation read is needed.

## Verification

Run `python3 scripts/check_structure.py` for local import targets and basic layer boundaries. Run `./scripts/verify.sh` for formatting, static analysis and the Flutter test suite. Record executed checks and unavailable device or staging checks in `harness/build-log.md`; a source-only verification is not a physical-device or staging result.
