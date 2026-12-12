# Phase 01 — identity

Status: Native Auth0 session and account journeys are implemented and locally tested; deployed tenant and staging verification remain.

## Objective
Inspect existing auth and API contracts; implement secure session restoration and onboarding.

## Scope and dependencies
Read AGENTS.md, GOALS.md, docs/INTEGRATION.md and current feature files. Confirm prerequisites from phase 00 and relevant existing backend contracts.

## Non-goals
No new auth service or unverified endpoints.

## Approval gate
Present exact scope, contract evidence, dependencies and unresolved decisions before implementation.

## Verification
Write or identify failing regression checks, implement minimal change, refactor only if needed. Run `./scripts/verify.sh` and focused checks: Auth expiry, logout and unauthorized access tests.

## Acceptance and handoff
Objective demonstrably met, no regressions, accessibility and privacy reviewed where relevant. Record actual command results and limitations in build-log.md; stop before next phase.

## Contract acceptance
Use docs/API_COVERAGE.csv for the relevant operations, docs/REALTIME.md for channel ownership, and docs/FEATURE_ACCEPTANCE.md for UI and failure requirements. Obtain missing DTOs/configuration before implementing; record per-operation evidence. Private chat remains blocked pending a separate approved contract.
