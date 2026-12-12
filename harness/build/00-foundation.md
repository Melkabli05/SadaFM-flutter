# Phase 00 — foundation

Status: Local implementation and regression checks pass; broader accessibility, large-text and device sign-off remains.

## Objective
Resolve dependencies, format and validate starter; verify narrow/wide layouts, all locales and theme modes.

## Scope and dependencies
Read AGENTS.md, GOALS.md, docs/INTEGRATION.md and current feature files. Verify SDK and baseline first.

## Non-goals
No backend integrations.

## Approval gate
Present exact scope, contract evidence, dependencies and unresolved decisions before implementation.

## Verification
Write or identify failing regression checks, implement minimal change, refactor only if needed. Run `./scripts/verify.sh` and focused checks: flutter analyze; flutter test; run on Android and iOS.

## Acceptance and handoff
Objective demonstrably met, no regressions, accessibility and privacy reviewed where relevant. Record actual command results and limitations in build-log.md; stop before next phase.
