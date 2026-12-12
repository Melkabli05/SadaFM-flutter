# Phase 02 — rooms

Status: Live service and LiveKit flows are implemented with local regression coverage; staging, real room audio, background and physical-device verification remain.

## Objective
Integrate existing room API and LiveKit; preserve one app-scoped session, microphone and reconnect.

## Scope and dependencies
Read AGENTS.md, GOALS.md, docs/INTEGRATION.md and current feature files. Confirm prerequisites from phase 01 and relevant existing backend contracts.

## Non-goals
No custom audio engine.

## Approval gate
Present exact scope, contract evidence, dependencies and unresolved decisions before implementation.

## Verification
Write or identify failing regression checks, implement minimal change, refactor only if needed. Run `./scripts/verify.sh` and focused checks: Physical-device background audio, permission and interruption tests.

## Acceptance and handoff
Objective demonstrably met, no regressions, accessibility and privacy reviewed where relevant. Record actual command results and limitations in build-log.md; stop before next phase.

## Contract acceptance
Use docs/API_COVERAGE.csv for the relevant operations, docs/REALTIME.md for channel ownership, and docs/FEATURE_ACCEPTANCE.md for UI and failure requirements. Obtain missing DTOs/configuration before implementing; record per-operation evidence. Private chat remains blocked pending a separate approved contract.
