# Phase 04 — social

Status: The server-backed People directory and account Profile overview now follow the Angular mobile flow. Relationship edge cases, achievements and staging/device verification remain part of this phase.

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

## Account Profile overview alignment

The Profile tab now presents the owner identity, actual follower/following totals from `GET /users/me`, the existing active-room return action, editable language matrix, conversation details, achievements link and localized member-since date. A short completion prompt appears only when both the bio and conversation interests/objectives are empty. The page composition moved into callback-driven `AccountProfileView`; the screen keeps API mutations and navigation. Profile edit/avatar responses that omit `socialStats` retain the last server snapshot until a subsequent profile read.

The user-service `UserProfileController.getMyProfile` returns the owner profile with `SocialStatsResponse`, and `UserProfileResponse` includes `createdAt`. Flutter model tests cover both fields and summary preservation; the account-journey test checks the displayed counts/date and contextual prompt. See the dated build-log evidence for the full verification result.

## Server-backed achievements

The achievements view parses the caller aggregate progress response into typed summary and badge models. It displays the unlocked/total count, points, practice counters and server-provided badge progress, with All, Earned, Words and Room filters. Filter selection is restorable, and loading, retry, refresh and empty states remain visible. Progress, permissions and points are not calculated or persisted locally.

The response fields were checked against `EngagementProgressResponse` and `EngagementProgressService` in SadaFM-live-communication-service. `test/achievements_test.dart` verifies the route, server summary and category filtering with a controlled response; it does not verify deployed service behavior. See the dated build log and API coverage entry for current verification evidence.
