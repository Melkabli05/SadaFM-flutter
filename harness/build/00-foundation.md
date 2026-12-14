# Phase 00 — foundation

Status: Shared responsive and accessibility foundations implemented and locally verified; physical accessibility sign-off remains.

## Objective
Keep the Flutter starter adaptable and accessible across narrow/wide windows, locales, theme modes, large text, split displays and platform motion preferences.

## Scope and dependencies
Read AGENTS.md, GOALS.md, docs/INTEGRATION.md and current feature files. Verify SDK and baseline first.

## Non-goals
No backend integrations or claims of device-level accessibility certification.

## Approval gate
Present exact scope, contract evidence, dependencies and unresolved decisions before implementation.

## Verification
Run `./scripts/verify.sh` and focused checks for the 320 dp/200% RTL view, adaptive breakpoints, hinge avoidance, tap-target sizes, labels, text contrast and both reduced-motion flags. Capture representative Android screens and run on available devices. Record unavailable iOS checks as blocked.

## Acceptance and handoff
Objective demonstrably met, no regressions, accessibility and privacy reviewed where relevant. Record actual command results and limitations in build-log.md; stop before next phase.
