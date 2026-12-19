# Phase 05 — messaging

Status: Native REST/SSE integration client-wired in the expressive redesign PR; native foreground voice notes and read-only message context are client-wired; deployed and physical-device verification remain open. The local prototype remains preview-only.

## Objective
Integrate verified chat APIs, requests, history, idempotency, events and unread state.

## Scope and dependencies
Read AGENTS.md, GOALS.md, docs/INTEGRATION.md and current feature files. Confirm prerequisites from phase 04 and relevant existing backend contracts.

## Non-goals
No fake delivery receipts or group chat.

## Approval gate
Present exact scope, contract evidence, dependencies and unresolved decisions before implementation.

## Verification
Write or identify failing regression checks, implement minimal change, refactor only if needed. Run `./scripts/verify.sh` and focused checks: Reconnect, authorization, duplicate prevention and request tests.

## Acceptance and handoff
Objective demonstrably met, no regressions, accessibility and privacy reviewed where relevant. Record actual command results and limitations in build-log.md; stop before next phase.

## Contract acceptance
Use docs/API_COVERAGE.csv for the relevant operations, docs/REALTIME.md for channel ownership, and docs/FEATURE_ACCEPTANCE.md for UI and failure requirements. Obtain missing DTOs/configuration before implementing; record per-operation evidence. The same-PR integration was approved and the user-service DM controller was audited at e9823bcc. Voice-note media, cross-client codecs, native-device lifecycle and staging still require release evidence.
