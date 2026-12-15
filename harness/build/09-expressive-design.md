# Phase 09 — Social Expressive design system

Status: Complete. The user-authorized Material 3 Expressive implementation is recorded in `harness/build-log.md`. This phase changes presentation and documentation only. Existing service contracts, feature state and release gates remain unchanged.

## Objective

Apply the Material 3 Expressive capabilities supported by the installed Flutter team's `material_ui` package to SadaFM's native voice, discovery, profile and achievement journeys. Keep chat and settings calm. Document implemented capabilities separately from Flutter patterns not available in the installed stable package.

## Scope

- Complete semantic Ocean & Coral themes for light, dark and high contrast, with generated supporting Material roles.
- Enable the package's official Expressive button variants and use its shape catalog intentionally.
- Make room discovery, room identity, stage controls, activity choices, profile identity and achievement progress easier to scan and use.
- Preserve Riverpod state, go_router flows, server-owned permission/state and the app-scoped voice session.
- Add focused theme/accessibility regression coverage and maintain DESIGN.md and the existing harness.

## Non-goals

- No backend/API changes, new state layer, Expressive widget framework or new package.
- No private-message or push-notification production behavior.
- No claim of full Material 3 Expressive component parity or a completed comparative usability study.

## Verification

Run `./scripts/verify.sh` with Flutter 3.50.3 on PATH. Run the controlled account integration on the attached Pixel 8a where available. Check representative rendered UI, inspect the diff, and record exact output and unavailable checks in `harness/build-log.md`.

## Acceptance

The system and changed screen paths match `DESIGN.md`; formatting, analysis, unit/widget checks pass; room actions remain permission-aware and available during scrolling; narrow RTL and reduced-motion tests pass; no API inventory or release status is promoted by visual changes alone.

## Ocean & Coral palette follow-up · 2026-12-13

Replaced Forest & Sand with the approved Ocean & Coral ColorScheme. Paired light Android API 35 discovery screenshots compare the committed Forest & Sand baseline and new palette at the same fixture layout. Additional captures show the new profile, dark appearance, Arabic RTL and 1.3× text. See `harness/screenshots/` and the dated build-log entry for exact commands, contrast results and platform limits. The preview is demo-only; no backend behavior or service contract changed.

## Systemwide interaction follow-up · 2026-12-15

Unified custom animation timings behind `SadaMotion`: instant 0 ms, fast 100 ms, standard 200 ms, emphasized 300 ms and extended 450 ms. Stage-action icon transitions already used the shared fast token; chat scroll-to-latest and room-reaction appearance now use the shared standard duration and curve. The resolver continues to honor Android remove-animations and iOS Reduce Motion. Native route, sheet and dialog transitions remain in use. Experimental spring constants were not added because they have not been tuned on physical devices; the installed Material components retain their built-in expressive feedback.
