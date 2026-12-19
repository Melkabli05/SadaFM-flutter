# Phase 07 — release

Status: Blocked — the release gate reports 0/126 staging-verified operations; no physical iPhone or Pixel is connected, and full Xcode is unavailable for iOS acceptance testing. CI now includes unsigned Android debug APK and iOS simulator build checks; their results must be checked independently.

## Objective
Validate security, accessibility, performance and real-device behavior; prepare distribution.

## Scope and dependencies
Read AGENTS.md, GOALS.md, docs/INTEGRATION.md and current feature files. Confirm prerequisites from phase 06 and relevant existing backend contracts.

## Non-goals
No deployment or signing secrets without approval.

## Approval gate
Present exact scope, contract evidence, dependencies and unresolved decisions before implementation.

## Verification
Write or identify failing regression checks, implement minimal change, refactor only if needed. Run `./scripts/verify.sh` and focused checks: Full regression suite, physical-device smoke tests and release checklist.

## Acceptance and handoff
Objective demonstrably met, no regressions, accessibility and privacy reviewed where relevant. Record actual command results and limitations in build-log.md; stop before next phase.

## Contract acceptance
Use docs/API_COVERAGE.csv for the relevant operations, docs/REALTIME.md for channel ownership, and docs/FEATURE_ACCEPTANCE.md for UI and failure requirements. Obtain missing DTOs/configuration before implementing; record per-operation evidence. Private chat remains blocked pending a separate approved contract.
