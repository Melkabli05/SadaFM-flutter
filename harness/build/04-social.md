# Phase 04 — social

Status: Server-backed profiles, relationships, presence and achievements are implemented and locally tested; staging verification remains.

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
