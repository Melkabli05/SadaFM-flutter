# Execution plan
Select one phase from harness/build, inspect existing implementation, propose scope, receive approval, implement smallest complete slice, verify and record evidence. Do not start the next phase automatically.

00 foundation verification → 01 identity and backend → 02 voice rooms → 03 engagements → 04 social and profile → 05 messaging → 06 notifications and settings → 07 release hardening.

The default native app now integrates most supplied contracts locally. The phase files and harness/build-log.md record the actual implementation, verification and remaining staging/device evidence; a locally wired feature is not automatically release-ready.

Mandatory contract audit: harness/build/08-contract-audit.md. Begin each integration phase by reading the supplied route inventory and resolving contract gaps.

## v0.6 follow-up
Use docs/MOBILE_EXPERIENCE.md as the mobile UX baseline. Verify the source on Flutter first, then complete each existing contract-backed vertical slice. Keep release blocked until runtime, integration and device checks pass.
