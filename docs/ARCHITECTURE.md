# Feature-first architecture · v0.5

This is a refactor of the actual v0.4 source, not a new implementation. UI routes, provider names, demo behavior, localization resources, theme and existing HTTP route methods are retained. The API adapter classes are intentionally renamed/split; internal imports and tests follow the new ownership. No additional repository layer is warranted until actual DTO mapping and synchronization are implemented.

## Ownership

| Feature | Responsibility |
|---|---|
| discovery | Room discovery screen and list API; uses room models and session |
| rooms | Room models, demo fixtures, session provider, participant stage, room API and screen |
| engagements | Activity model, launcher and activity API; selected activity remains in room session |
| people | Person model, fixtures, people discovery, search and presence APIs |
| connections | Follow/block providers, connection screens, reusable follow button and social API |
| chats | Message and chat state models, shared chat provider, separate inbox and conversation screens, bubble/composer widgets |
| notifications | Notification providers, screen and API |
| profile | Profile model/provider, separate view/edit screens and profile API |
| achievements | Existing badge preview and progress API |
| settings | Theme/locale providers, settings screen and preferences API |

Authentication and onboarding were not implemented in v0.4; they remain planned and no empty feature folders were created. Private messaging remains local-only because the supplied contract does not include messaging routes. The existing model classes are demo models, not verified server DTOs.

## Dependency rules

- Route screens compose widgets and watch providers. No feature imports another route screen.
- Models are separate from Riverpod controllers. Data adapters depend on the shared HTTP client, not presentation.
- `connections` is the single source of local follow/block state. `rooms` owns the current room session. `settings` owns theme and locale state.
- Locale-aware language and level labels live in `l10n/language_labels.dart`, not in a route screen.
- Use native Material widgets and the existing centralized theme. Extract meaningful product components, not generic wrappers.
- Add repositories only when real persistence, synchronization or multiple data sources justify them. Do not invent backend contracts.

## Actual source tree

```text
lib/
├── app/
│   ├── app.dart
│   └── router.dart
├── core/
│   └── network/
│       ├── api_client.dart
│       └── cursor_query.dart
├── design_system/
│   ├── theme.dart
│   └── widgets.dart
├── features/
│   ├── achievements/
│   │   ├── data/
│   │   │   └── achievements_api.dart
│   │   └── presentation/
│   │       └── widgets/
│   │           └── achievement_preview.dart
│   ├── chats/
│   │   ├── models/
│   │   │   ├── chat_state.dart
│   │   │   └── message.dart
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── chat_provider.dart
│   │       ├── screens/
│   │       │   ├── conversation_screen.dart
│   │       │   └── inbox_screen.dart
│   │       └── widgets/
│   │           ├── message_bubble.dart
│   │           └── message_composer.dart
│   ├── connections/
│   │   ├── data/
│   │   │   └── connections_api.dart
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── connections_provider.dart
│   │       ├── screens/
│   │       │   └── connections_screen.dart
│   │       └── widgets/
│   │           └── follow_button.dart
│   ├── discovery/
│   │   ├── data/
│   │   │   └── discovery_api.dart
│   │   └── presentation/
│   │       └── screens/
│   │           └── rooms_screen.dart
│   ├── engagements/
│   │   ├── data/
│   │   │   └── engagement_api.dart
│   │   ├── models/
│   │   │   └── activity.dart
│   │   └── presentation/
│   │       └── widgets/
│   │           └── activity_launcher.dart
│   ├── notifications/
│   │   ├── data/
│   │   │   └── notifications_api.dart
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── notifications_provider.dart
│   │       └── screens/
│   │           └── alerts_screen.dart
│   ├── people/
│   │   ├── data/
│   │   │   ├── demo_people.dart
│   │   │   ├── people_api.dart
│   │   │   └── presence_api.dart
│   │   ├── models/
│   │   │   └── person.dart
│   │   └── presentation/
│   │       └── screens/
│   │           └── people_screen.dart
│   ├── profile/
│   │   ├── data/
│   │   │   └── profile_api.dart
│   │   ├── models/
│   │   │   └── profile_data.dart
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── profile_provider.dart
│   │       └── screens/
│   │           ├── edit_profile_screen.dart
│   │           └── profile_screen.dart
│   ├── rooms/
│   │   ├── data/
│   │   │   ├── demo_rooms.dart
│   │   │   └── room_api.dart
│   │   ├── models/
│   │   │   ├── room.dart
│   │   │   └── room_session.dart
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── room_session_provider.dart
│   │       ├── screens/
│   │       │   └── room_screen.dart
│   │       └── widgets/
│   │           └── participant_stage.dart
│   └── settings/
│       ├── data/
│       │   └── preferences_api.dart
│       └── presentation/
│           ├── providers/
│           │   └── preferences_provider.dart
│           └── screens/
│               └── settings_screen.dart
├── l10n/
│   ├── app_ar.arb
│   ├── app_en.arb
│   ├── app_fr.arb
│   └── language_labels.dart
├── layout/
│   └── app_shell.dart
└── main.dart
```

## Verification

The structural checker validates local import targets (excluding generated localization output) and simple layer boundaries. Adapter method inventory was compared with the original v0.4 archive. ARB files are byte-identical. Flutter and Dart are not installed in the packaging environment; formatting, compilation, analyzer, widget tests and device verification remain pending. Run `./bootstrap.sh` and `./scripts/verify.sh` on a Flutter-enabled machine.
