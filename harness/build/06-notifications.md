# Phase 06 — notifications

Status: Server-backed inbox, SSE replay, deep links and preferences are implemented and locally tested. FCM token lifecycle and delivery remain blocked on native Firebase app configuration and staging verification.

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
Use docs/API_COVERAGE.csv for the relevant operations, docs/REALTIME.md for channel ownership, and docs/FEATURE_ACCEPTANCE.md for UI and failure requirements. Obtain missing DTOs/configuration before implementing; record per-operation evidence. Private chat remains blocked pending a separate approved contract.
