# Execution plan
Select one phase from harness/build, inspect existing implementation, propose scope, receive approval, implement smallest complete slice, verify and record evidence. Do not start the next phase automatically.

00 foundation verification → 01 identity and backend → 02 voice rooms → 03 engagements → 04 social and profile → 05 messaging → 06 notifications and settings → 07 release hardening.

The default native app now integrates most supplied contracts locally. The phase files and harness/build-log.md record the actual implementation, verification and remaining staging/device evidence; a locally wired feature is not automatically release-ready.

Mandatory contract audit: harness/build/08-contract-audit.md. Begin each integration phase by reading the supplied route inventory and resolving contract gaps.

## v0.6 follow-up
Use `DESIGN.md` as the authoritative visual baseline and `docs/MOBILE_EXPERIENCE.md` for current implementation boundaries. Phase 09 records the completed user-authorized Material 3 Expressive pass. Preserve existing contract-backed state and tests in future changes. Keep release blocked until runtime, integration, staging and device checks pass.

## v0.7 native platform follow-up
The attached Android/iOS experience requirements authorize incremental platform work. Phase 10 tracks platform adaptation, device verification and store-readiness evidence. The first implementation slice adds iOS tabs and adaptive confirmation actions, medium-width discovery columns, and a code-backed platform readiness audit. Audio lifecycle, report/support workflows, external account deletion, push delivery, iOS device verification and store declarations remain open until supported by real platform or backend contracts. Do not treat this slice as completion of the full platform phase.

## v0.8 accessibility and adaptive design follow-up
The app-wide accessibility brief authorizes a Flutter accessibility/adaptive pass. Continue from `harness/build/00-foundation.md` and phase 10: centralize current-window breakpoints, keep single-pane routes clear of fold hinges, honor full `TextScaler` metrics and Android/iOS reduced-motion settings, then verify semantics, target sizes, contrast, keyboard behavior, RTL, landscape and high-contrast variants. Record screenshot provenance and distinguish emulator/fixture evidence from physical-device checks. Do not claim VoiceOver/TalkBack certification without manual platform testing.
