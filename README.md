# SadaFM Mobile · Flutter starter

A feature-first, Material 3 prototype of the SadaFM mobile client for iOS and Android (web preview optional). All content is local demonstration data. No authentication, networking, audio capture, push notifications, server writes or private messages to real users are implemented.

## Quick start (macOS / Linux)

Install stable Flutter with Dart 3.10+ and run `flutter doctor`. On macOS, install Xcode for iOS and Android Studio for Android if needed.

```sh
cd sadafm-mobile-expressive
chmod +x bootstrap.sh
./bootstrap.sh
flutter devices
flutter run
```

For an iOS simulator use `open -a Simulator`, then `flutter run -d ios` or select the actual device ID from `flutter devices`. For web preview use `flutter run -d chrome`.

The bootstrap creates missing native platform folders in a temporary project and copies only those folders, preserving the authored Dart code, assets, tests and pubspec. On Windows, use the same commands manually in PowerShell with a temporary Flutter project. Native folders are not pre-generated in this archive. Review the generated identifiers (`com.sadafm.sadafm_mobile`) before release. Dependency versions are compatible-range proposals, not a resolved lockfile; commit the generated pubspec.lock after successful resolution. The current environment has no Flutter SDK, so compilation, analysis and tests have NOT been executed.

## Included screens
- Room discovery with language filters, local join/leave and microphone state.
- Voice-room stage, horizontally scrolling audience, local comments and activity sheet (no audio).
- People discovery, search, shared follow state and quick profile with chat entry.
- Inbox, conversation, local send, unread state, accept/decline request.
- Alerts with unread filtering and mark-all-read.
- Profile, edit name/bio, languages and sample achievements.
- Settings with live theme and locale switching. Settings and content reset on restart.
- Responsive five-destination navigation, navigation rail on wide windows and minimized room controller on the app shell.

## Architecture
`lib/app` owns routing and app assembly. `lib/core` holds cross-feature preferences. `lib/design_system` contains centralized theme and shared UI. `lib/layout` owns navigation and the minimized room. `lib/features` owns each feature's local models, state and UI. `lib/l10n` holds English, French and Arabic ARB resources.

Riverpod Notifier providers own shared demo state; widgets own input controllers and temporary filters. go_router StatefulShellRoute preserves navigation branches. Material localization delegates supply RTL direction. Sample user-generated content is deliberately not translated.

## Validation
`flutter analyze`, `flutter test` and physical-device smoke tests are required before integration. Tests cover room state, message requests, unread state and opening the discovery screen. They are supplied but unexecuted. Verify Arabic bidirectional messages, text scaling, narrow screens, keyboard handling, navigation and dark contrast. This is not a production app.

See `docs/INTEGRATION.md` and `AGENTS.md` for the implementation path.

## Expressive revision and Codex harness
Version 0.2 introduces stronger typography, tonal component themes, discovery search, room switching confirmation, shared room comments, activity previews, refined chat and alerts, and improved profile empty states. This remains a demo. See docs/DESIGN_SYSTEM.md.

The repository includes a lightweight Codex engineering harness, not a bundled Codex executable or an in-app AI service. Open the project in Codex or run `codex` from the repository after installing the CLI. Ask it to read AGENTS.md and execute phase 00 from PLANS.md. GOALS.md defines outcomes; PROMPTS.md offers repeatable tasks; harness/build contains bounded phase plans; harness/build-log.md records actual evidence. Project skills live under .agents/skills. Run `./scripts/verify.sh` after bootstrap. No automatic remote writes or dependency expansion.

## v0.3 contract-aligned starter
See docs/API_REFERENCE.md (102 client HTTP operations), API_COVERAGE.csv/json, REALTIME.md, CONTRACT_GAPS.md and FEATURE_ACCEPTANCE.md. This upgrade adds audited route coverage and detailed Codex gates, not live API integration. The starter still uses local demo data. Private messages have no supplied API. Full DTOs, Auth0 configuration, base URLs and Flutter SDK are missing.

## v0.4 feature audit
See [IMPLEMENTATION_STATUS.md](docs/IMPLEMENTATION_STATUS.md) for exact source changes and outstanding integration work. New local interactions and HTTP adapters are not a production implementation. Use `python3 scripts/check_release.py` for the API release audit; it fails until every mobile operation has verification evidence. Start with `./bootstrap.sh` on a Flutter-enabled machine. No runtime tests were executed in the packaging environment.

## v0.5 feature-first refactor
All existing features are organized by responsibility. See [architecture](docs/ARCHITECTURE.md) for the actual tree and migration notes. Feature-owned route adapters replace the combined UserApi/LiveApi; the shared HTTP client remains unchanged. No new dependencies or backend integrations were added. Run `python3 scripts/check_structure.py` before bootstrap; Flutter verification remains mandatory.

## v0.6 — Intelligent Expressive Experience
See [mobile experience](docs/MOBILE_EXPERIENCE.md) and [verification](docs/V06_VERIFICATION.md). Local demo source; use `./bootstrap.sh` on an installed Flutter SDK. Backend, audio and push are not yet integrated. Production release gate remains intentionally blocked.
