# Integration plan

## Verify the existing platform first
Inspect the Angular client and backend OpenAPI definitions; record endpoint, auth method, DTOs, error shape, pagination and event contracts. Do not invent endpoints. Reuse user-service relationships, room permissions, achievements and notifications. The original private chat specification was a proposal; the native implementation now uses the audited authenticated `/api/v1/dm` controller at user-service revision `e9823bcc`.

## Incremental delivery
1. Auth0 native PKCE login, credential storage/refresh and DPoP proofs for authenticated HTTP and SSE are implemented. Keep environment configuration out of source and verify the native client's API grant and session lifecycle against staging.
2. Production room discovery uses authenticated keyset pages and a language-scoped SSE feed. It shows loading, empty, retry and pagination states, restores search/filter context and ignores obsolete page responses after a language change. The service supports target-language filtering but not free-text room search; the client searches only loaded records and labels that scope. Keep Riverpod as the presentation state owner.
3. The official LiveKit Flutter SDK, backend-issued room tokens and one app-scoped audio session are integrated. The app joins muted, handles permission denial, Bluetooth permission recovery and reconnect, and keeps audio state separate from routes. Background audio, phone interruption, deployed service behavior, store requirements and physical-device routing still need evidence; an SDK integration is not a device verification.
4. Profile, relationship, notification and preference flows use verified backend contracts. Preserve server-authoritative relationship, match, unread and preference state; do not reintroduce local demo providers in production routes.
5. Implement private messaging against the approved contract: membership authorization, requests, rate limits, idempotency, persistent ordering, cursor history, retries, realtime reconciliation and moderation. Do not call a local message sent until server acknowledgement. Add blocking and reporting before public launch.
6. Add native push registration and revocation, preference-aware delivery and deep links. Keep push delivery separate from persistent inbox state.
7. Add persisted appearance/locale preferences, then expand activities, room moderation, profile management and achievements using verified contracts.

## Safety gates
Authentication and per-resource authorization must be server-side. Never store sensitive tokens in ordinary preferences. No real user content should be logged. Establish deletion/retention, age safeguards and moderation policy before shipping messaging. No claims of E2EE unless implemented and verified.

## References
- https://docs.flutter.dev/app-architecture
- https://docs.flutter.dev/ui/internationalization
- https://pub.dev/packages/flutter_riverpod
- https://pub.dev/packages/go_router
- https://docs.livekit.io/client-sdk-flutter/

## Contract update
The user-provided route map is now recorded in API_REFERENCE.md. REALTIME.md supersedes any generic WebSocket plan for voice rooms and notifications. Private chat uses the audited authenticated DM REST contract and shared notification SSE reconciliation; see API_COVERAGE for per-operation evidence. See CONTRACT_GAPS.md before implementing.
