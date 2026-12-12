# Execution plan
Select one phase from harness/build, inspect existing implementation, propose scope, receive approval, implement smallest complete slice, verify and record evidence. Do not start the next phase automatically.

00 foundation verification → 01 identity and backend → 02 voice rooms → 03 engagements → 04 social and profile → 05 messaging → 06 notifications and settings → 07 release hardening.

The default native app now integrates most supplied contracts locally. The phase files and harness/build-log.md record the actual implementation, verification and remaining staging/device evidence; a locally wired feature is not automatically release-ready.

Mandatory contract audit: harness/build/08-contract-audit.md. Begin each integration phase by reading the supplied route inventory and resolving contract gaps.

## v0.6 follow-up
Use `DESIGN.md` as the authoritative visual baseline and `docs/MOBILE_EXPERIENCE.md` for current implementation boundaries. Phase 09 records the completed user-authorized Material 3 Expressive pass. Preserve existing contract-backed state and tests in future changes. Keep release blocked until runtime, integration, staging and device checks pass.
