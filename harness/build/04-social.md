# Phase 04 — social

Status: The server-backed People directory now follows the Angular mobile discovery flow. Profiles, relationships, presence and achievements remain part of this phase; staging and device verification remain.

## Objective
Integrate profiles, relationships, blocking and achievements; retain cohesive shared UI.

## Scope and dependencies
Read AGENTS.md, GOALS.md, docs/INTEGRATION.md and current feature files. Confirm prerequisites from phase 03 and relevant existing backend contracts.

## Non-goals
No independent relationship cache per screen.

## Approval gate
Present exact scope, contract evidence, dependencies and unresolved decisions before implementation.

## Verification
Write or identify failing regression checks, implement minimal change, refactor only if needed. Run `./scripts/verify.sh` and focused checks: Follow/block consistency, edit validation and privacy tests.

## Acceptance and handoff
Objective demonstrably met, no regressions, accessibility and privacy reviewed where relevant. Record actual command results and limitations in build-log.md; stop before next phase.

## Contract acceptance
Use docs/API_COVERAGE.csv for the relevant operations, docs/REALTIME.md for channel ownership, and docs/FEATURE_ACCEPTANCE.md for UI and failure requirements. Obtain missing DTOs/configuration before implementing; record per-operation evidence. Private chat remains blocked pending a separate approved contract.

## People directory mobile alignment

The production People tab uses `/users/matchmaking` for For you results, `/users/explore` for general discovery and `/users/search` for typed search. Matchmaking maps the user's learning-language filter to `nativeLang` and spoken-language filter to `learningLang`; Explore sends those filters as `spokenLang` and `learningLang`. These parameters are declared by `UserProfileController` in SadaFM-user-service and match `PeopleStore`/`PeopleFacade` in SadaFM-frontend. The Flutter feature does not add backend routes or local scoring.

The Riverpod screen container owns restored search/view/filter state, pagination, follow and block operations. Its callback-driven view shows section switching, search, a language-filter sheet, quick matchmaking chips, server match reasons, live presence, empty/error recovery and adaptive match cards. Following rows retain their live-alert preference shortcut, and the room-invite sheet continues to use the same search provider and API.

This slice passed the full `./scripts/verify.sh` suite, including the added matchmaking/Explore filter contract check and the Following live-alert preference journey. It also passed `flutter analyze --no-pub` and `scripts/check_structure.py`. No APK build, screenshot or physical-device interaction was run for this slice; see the dated build log entry for exact commands and remaining verification limits.
