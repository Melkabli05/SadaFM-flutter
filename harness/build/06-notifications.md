# Phase 06 — notifications

Status: The Flutter inbox now follows the Angular mobile categories and the verified server cursor contract. Local UI/API-contract coverage passes. Native token registration/revocation, permission and tap handling are client-wired using the approved FlutterFire packages. Actual Firebase app options, signed APNs, backend DM delivery and end-to-end device/staging verification remain pending.

## Objective
Integrate alert state, native push and preferences, deep links and privacy.

## Scope and dependencies
Read AGENTS.md, GOALS.md, docs/INTEGRATION.md and current feature files. Confirm prerequisites from phase 05 and relevant existing backend contracts.

## Non-goals
No duplicate chat and alert counters.

## Approval gate
Present exact scope, contract evidence, dependencies and unresolved decisions before implementation.

## Verification
Write or identify failing regression checks, implement minimal change, refactor only if needed. Run `./scripts/verify.sh` and focused checks: Device token, permission, deep link and mute tests.

## Acceptance and handoff
Objective demonstrably met, no regressions, accessibility and privacy reviewed where relevant. Record actual command results and limitations in build-log.md; stop before next phase.

## Contract acceptance
Use docs/API_COVERAGE.csv for the relevant operations, docs/REALTIME.md for channel ownership, and docs/FEATURE_ACCEPTANCE.md for UI and failure requirements. Obtain missing DTOs/configuration before implementing; record per-operation evidence. Private chat is now client-wired against the approved DM contract; background DM notification presentation still requires native backend delivery configuration.

## Mobile web alignment — 2026-12-14

The production Flutter inbox presents All, Unread, Rooms and Social filters, locally filtering cursor-loaded notifications as the Angular mobile inbox does. Notification rows provide actor identity, event text, relative time, read state, profile/deep-link navigation, mark-read and removal actions. The native menu exposes mark-all-read, notification settings and filtered history clearing. Empty, initial-load, pagination, request-error and SSE-reconnect states are represented. Filter selection survives process restoration.

Contract review confirmed that `GET /notifications` returns cursor metadata without a server-side category query parameter. Filtered deletion uses the existing `DELETE /notifications?filter=all|unread|live|social` contract. The screen does not imply that changing a category fetches a separately filtered server page. No native push-permission prompt or delivery control was added because this build has no Firebase token lifecycle.

`./scripts/verify.sh` passed structure checks across 162 Dart files, formatting across 163 Dart files with zero changes, analysis with no findings, and all 145 unit/widget tests. The account-journey test covers category selection and recovery actions. `git diff --check` passed. No APK, screenshot, staging endpoint or physical device was used for this slice.
