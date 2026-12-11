# Execution plan
Select one phase from harness/build, inspect existing implementation, propose scope, receive approval, implement smallest complete slice, verify and record evidence. Do not start the next phase automatically.

00 foundation verification → 01 identity and backend → 02 voice rooms → 03 engagements → 04 social and profile → 05 messaging → 06 notifications and settings → 07 release hardening.

The local demo exists across all these feature areas, but production integration is not complete. See harness/build-log.md for observed evidence rather than interpreting this plan as progress.

Mandatory contract audit: harness/build/08-contract-audit.md. Begin each integration phase by reading the supplied route inventory and resolving contract gaps.

## v0.6 follow-up
Use docs/MOBILE_EXPERIENCE.md as the mobile UX baseline. Verify the source on Flutter first, then complete each existing contract-backed vertical slice. Keep release blocked until runtime, integration and device checks pass.
